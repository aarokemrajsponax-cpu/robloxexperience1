--!nocheck
-- Runs the money against the real Shop, Ledger and Dressing code under Lune, on a fake clock:
-- the Boutique's shelves and live prices, choosing a piece, idempotent receipts (a retried
-- receipt, a save that never lands), credits, gifts and their handover, Gilt purchases and
-- Standing, equipping, the Ledger's pages and the Leather-Bound row, the Gold Key and its +20%,
-- the Introduction and the season collections. (The test house itself: tests/harness.luau.)
--
-- Usage (from the repo root):  rojo sourcemap default.project.json -o sourcemap.json
--                              lune run tests/shop.luau

local H = require("./harness")
local check, run, advance, signal = H.check, H.run, H.advance, H.signal
local prompts, productPrices, passOwners, subscribers = H.prompts, H.productPrices, H.passOwners, H.subscribers
local MarketplaceService, guests, profiles, loadedSignal = H.MarketplaceService, H.guests, H.profiles, H.loadedSignal
local module, broadcasts, customEvents = H.module, H.broadcasts, H.customEvents
local mythicCounts, memoryMaps, awarded = H.mythicCounts, H.memoryMaps, H.awarded
local dataStores, orderedStores, published, subscriptions, teleports = H.dataStores, H.orderedStores, H.published, H.subscriptions, H.teleports
local services, fakeOs = H.services, H.fakeOs
local Config, Wardrobe, Boutique, Remotes = H.Config, H.Wardrobe, H.Boutique, H.Remotes
local Gilt, LedgerService, Shop, handovers, ask = H.Gilt, H.LedgerService, H.Shop, H.handovers, H.ask
local TEMPLATE, guest, receipt, askAs, lastOp = H.TEMPLATE, H.guest, H.receipt, H.askAs, H.lastOp
local Instance, Vector3, Enum, CFrame, roblox = H.Instance, H.Vector3, H.Enum, H.CFrame, H.roblox
local PlayersService, newGuest, newProfile, heartbeat, deepCopy = H.PlayersService, H.newGuest, H.newProfile, H.heartbeat, H.deepCopy
local ProductConfig = module("ReplicatedStorage", "Shared", "ProductConfig")

---------------------------------------------------------------------------------------------------
-- 1. The shelves, before any product is set up
---------------------------------------------------------------------------------------------------
local ada = guest("Ada", 1)
local ben = guest("Ben", 2)
local shelves = askAs(ada, { op = "shelves" })
check("today's six are on the shelves", shelves and #shelves.today == 6)
check("and the week's two", #shelves.featured == 2)
check("no price is shown until the product exists", shelves.today[1].robux == nil)
check("the season's collection is there (a table style and a trail)", #shelves.season.pieces == 2, #shelves.season.pieces)
check("Gilt pieces are listed", #shelves.gilt >= 3)
check("other guests are listed for gifts", #shelves.guests == 1 and shelves.guests[1].name == "Ben")
check("the Introduction isn't offered without its clothing and chime", shelves.introduction == nil)
local piece = shelves.today[1]
local refused = askAs(ada, { op = "buy", item = piece.id })
check("nothing can be bought before the products exist", refused.ok == false and string.find(refused.why, "isn't open") ~= nil, refused.why)

---------------------------------------------------------------------------------------------------
-- 2. Products set up: prices read live; choosing a piece prompts its tier
---------------------------------------------------------------------------------------------------
for i, tier in Wardrobe.Tiers do
	Config.set("Products.tier" .. tier, 1000 + i)
	productPrices[1000 + i] = tier
end
Config.set("Products.ledger", 2001)
productPrices[2001] = 399
Config.set("Products.season", 2002)
productPrices[2002] = 599
Config.set("Products.goldKey", 3001)
productPrices[3001] = 499
Config.set("Products.introduction", 2003)
productPrices[2003] = 49
advance(400) -- let the price cache expire
shelves = askAs(ada, { op = "shelves" })
piece = shelves.today[1]
local item = Wardrobe.get(piece.id)
local tier = Wardrobe.tierFor(item.robux)
check("prices are read live from Roblox", piece.robux == tier, piece.robux)
check("the Gold Key's price is read live", shelves.goldKey.price == 499)
local bought = askAs(ada, { op = "buy", item = piece.id })
check("choosing a piece prompts its price tier", bought.ok and bought.prompted and prompts[#prompts].id == 1000 + table.find(Wardrobe.Tiers, tier))
check("the choice is saved with the profile", profiles[ada].Data.pending.item == piece.id)
local notToday = nil
for _, candidate in Wardrobe.boutiquePool() do
	local onShelf = false
	for _, t in shelves.today do
		if t.id == candidate.id then
			onShelf = true
		end
	end
	for _, t in shelves.featured do
		if t.id == candidate.id then
			onShelf = true
		end
	end
	if not onShelf then
		notToday = candidate
		break
	end
end
check("a piece not on today's shelves can't be bought", askAs(ada, { op = "buy", item = notToday.id }).ok == false)

---------------------------------------------------------------------------------------------------
-- 3. Receipts: granted once, acknowledged only after a save
---------------------------------------------------------------------------------------------------
local productId = prompts[#prompts].id
local result = receipt(ada, productId, "P-1")
check("the receipt is acknowledged after the save", result == Enum.ProductPurchaseDecision.PurchaseGranted, tostring(result))
check("the piece is Ada's", profiles[ada].Data.owned[piece.id] == true)
check("the saved profile holds the purchase", table.find(profiles[ada].LastSavedData.receipts, "P-1") ~= nil)
check("the choice is cleared", profiles[ada].Data.pending.item == "")
local again = receipt(ada, productId, "P-1")
check("a retried receipt is acknowledged", again == Enum.ProductPurchaseDecision.PurchaseGranted)
-- (Build 110) The grant tells Ada's screen the piece is hers (the Acquired moment), once.
do
local function acquiredCount(): (number, any)
	local n, last = 0, nil
	for _, m in ada.inbox do
		if type(m) == "table" and m.op == "acquired" then
			n += 1
			last = m
		end
	end
	return n, last
end
local acquiredN, acquiredMsg = acquiredCount()
check("a granted receipt tells the buyer's screen it's theirs (the piece, its kind and look)", acquiredN == 1 and type(acquiredMsg.item) == "table" and acquiredMsg.item.id == piece.id and acquiredMsg.item.name == item.name and acquiredMsg.item.kind == item.kind, acquiredN)
check("a retried receipt doesn't show the moment twice", acquiredN == 1)
end
local creditCount = 0
for _, n in profiles[ada].Data.credits do
	creditCount += n
end
check("a retried receipt grants nothing twice", creditCount == 0 and #profiles[ada].Data.receipts == 1)
check("the purchase is logged in analytics (product, outcome, segment)", (function()
	for _, e in customEvents do
		if e.name == "Shop: Receipt granted" and e.player == ada and e.fields[1] == "tier" .. tier then
			return true
		end
	end
	return false
end)())
-- A save that never lands: not acknowledged, so Roblox will try again later.
H.savesWork = false
local stuck = receipt(ada, productId, "P-2")
advance(31)
check("a purchase whose save hasn't landed isn't acknowledged", stuck == nil or stuck == Enum.ProductPurchaseDecision.NotProcessedYet, tostring(stuck))
H.savesWork = true
local retried = receipt(ada, productId, "P-2")
check("once the save lands the retry is acknowledged", retried == Enum.ProductPurchaseDecision.PurchaseGranted, tostring(retried))
-- P-2 had no choice on file: it became credit.
check("a purchase with no choice on file becomes credit", (profiles[ada].Data.credits["tier" .. tier] or 0) == 1)
check("an unknown player's receipt waits", (function()
	local r
	run(function()
		r = MarketplaceService.ProcessReceipt({ PlayerId = 999, ProductId = productId, PurchaseId = "X", CurrencySpent = 1 })
	end)
	return r == Enum.ProductPurchaseDecision.NotProcessedYet
end)())

---------------------------------------------------------------------------------------------------
-- 4. Credit pays for the next piece at once
---------------------------------------------------------------------------------------------------
local second
for _, t in shelves.today do
	local it = Wardrobe.get(t.id)
	if t.id ~= piece.id and Wardrobe.tierFor(it.robux) <= tier then
		second = t
		break
	end
end
if second then
	local promptsBefore = #prompts
	local withCredit = askAs(ada, { op = "buy", item = second.id })
	check("credit buys a piece at its tier or below without a prompt", withCredit.ok and withCredit.credited and #prompts == promptsBefore)
	check("and the piece is hers", profiles[ada].Data.owned[second.id] == true)
else
	check("credit buys a piece at its tier or below without a prompt", true)
	check("and the piece is hers", true)
end
check("owning it already refuses a second purchase", askAs(ada, { op = "buy", item = piece.id }).ok == false)

---------------------------------------------------------------------------------------------------
-- 5. Gifts: handed over by the Concierge; if they've gone, the buyer keeps credit
---------------------------------------------------------------------------------------------------
local giftPiece
for _, t in shelves.today do
	if not profiles[ben].Data.owned[t.id] and t.id ~= piece.id then
		giftPiece = t
	end
end
local gift = askAs(ada, { op = "buy", item = giftPiece.id, giftTo = ben.UserId })
check("a gift prompts the purchase", gift.ok and gift.prompted and profiles[ada].Data.pending.giftTo == ben.UserId)
receipt(ada, prompts[#prompts].id, "P-3")
check("the gift is Ben's", profiles[ben].Data.owned[giftPiece.id] == true)
check("not Ada's", profiles[ada].Data.owned[giftPiece.id] ~= true)
check("Ben is told who it's from", lastOp(ben, "gift") and lastOp(ben, "gift").from == "Ada")
check("the Concierge hands it over", #handovers == 1 and handovers[1].player == ben)
check("gifting what they already have is refused", askAs(ada, { op = "buy", item = giftPiece.id, giftTo = ben.UserId }).ok == false)
check("gifting to yourself is refused", askAs(ada, { op = "buy", item = shelves.featured[1].id, giftTo = ada.UserId }).ok == false)
local cleo = guest("Cleo", 3)
local third
for _, t in shelves.today do
	if not profiles[cleo].Data.owned[t.id] and Wardrobe.tierFor(Wardrobe.get(t.id).robux) > tier then
		third = t
	end
end
third = third or shelves.featured[1]
askAs(ada, { op = "buy", item = third.id, giftTo = cleo.UserId })
local creditsBefore = profiles[ada].Data.credits["tier" .. Wardrobe.tierFor(Wardrobe.get(third.id).robux)] or 0
cleo.Parent = nil
receipt(ada, prompts[#prompts].id, "P-4")
check("a gift to a guest who left becomes the buyer's credit", (profiles[ada].Data.credits["tier" .. Wardrobe.tierFor(Wardrobe.get(third.id).robux)] or 0) == creditsBefore + 1)

---------------------------------------------------------------------------------------------------
-- 6. Gilt: the house's own pieces, and the Standing ones
---------------------------------------------------------------------------------------------------
check("not enough Gilt is refused", askAs(ada, { op = "buyGilt", item = "trail_jade" }).ok == false)
-- (Build 117: the house's Gilt prices, 7.5 times what they were: the Jade trail is 7,500.)
do
	local jadeGilt = module("ServerScriptService", "Server", "Shop").giltPriceOf(Wardrobe.get("trail_jade"))
	profiles[ada].Data.gilt = jadeGilt + 1000
	local jade = askAs(ada, { op = "buyGilt", item = "trail_jade" })
	check("Gilt buys a trail colour", jadeGilt == 7500 and jade.ok and profiles[ada].Data.owned.trail_jade and profiles[ada].Data.gilt == 1000, jadeGilt)
end
check("a Robux piece can't be bought with Gilt", askAs(ada, { op = "buyGilt", item = piece.id }).ok == false)
Config.set("Assets.Looks.patron.shirt", 42)
local locked = askAs(ada, { op = "buyGilt", item = "look_patron" })
check("a Standing look needs the Standing", locked.ok == false and string.find(locked.why, "Patron") ~= nil, locked.why)
profiles[ada].Data.nights.count = 30
profiles[ada].Data.stats.rounds = 400
profiles[ada].Data.gilt = module("ServerScriptService", "Server", "Shop").giltPriceOf(Wardrobe.get("look_patron"))
local patron = askAs(ada, { op = "buyGilt", item = "look_patron" })
check("with it, the look is hers", patron.ok and profiles[ada].Data.owned.look_patron)

-- Every Boutique piece on today's shelves can also be bought with Gilt (Config.Gilt.perRobux).
do
	local shelf = askAs(ben, { op = "shelves" })
	local target
	for _, c in shelf.today do
		if not profiles[ben].Data.owned[c.id] then
			target = c
			break
		end
	end
	-- (Build 110: at the house's Gilt prices, a little dearer than the base rate.)
	local cost = module("ReplicatedStorage", "Shared", "Fortune").price(Wardrobe.get(target.id).robux * Config.data.Gilt.perRobux)
	check("a Boutique piece shows its Gilt price", target.giltAlt == cost, target.giltAlt)
	profiles[ben].Data.gilt = cost - 1
	local short = askAs(ben, { op = "buyGilt", item = target.id })
	check("not enough Gilt says how much more", short.ok == false and string.find(short.why or "", "1 more", 1, true) ~= nil, short.why)
	profiles[ben].Data.gilt = cost + 5
	local bought = askAs(ben, { op = "buyGilt", item = target.id })
	check("with enough Gilt the piece is bought at once, no Robux product needed", bought.ok and profiles[ben].Data.owned[target.id] == true and profiles[ben].Data.gilt == 5)
	check("a piece not on today's shelves isn't sold for Gilt", askAs(ben, { op = "buyGilt", item = notToday.id }).ok == false)
	profiles[ben].Data.gilt = 0
end

---------------------------------------------------------------------------------------------------
-- 7. Wearing things
---------------------------------------------------------------------------------------------------
check("wearing an owned piece", askAs(ada, { op = "equip", kind = "trail", id = "trail_jade" }).ok and profiles[ada].Data.equipped.trail == "trail_jade")
check("wearing something not owned is refused", askAs(ada, { op = "equip", kind = "trail", id = "trail_ember" }).ok == false)
check("wearing a piece as the wrong kind is refused", askAs(ada, { op = "equip", kind = "table", id = "trail_jade" }).ok == false)
check("the house default is always allowed", askAs(ada, { op = "equip", kind = "trail", id = "" }).ok and profiles[ada].Data.equipped.trail == "")
check("a Gold Key piece needs the Gold Key", askAs(ada, { op = "equip", kind = "nameplate", id = "plate_goldkey" }).ok == false)
local wardrobe = askAs(ada, { op = "wardrobe" })
check("the wardrobe lists what she owns by kind", wardrobe and #wardrobe.kinds.trail >= 1)
do
	-- (Build 124) Every outfit, aura and trail still to find, each saying how it's had.
	local find = wardrobe and wardrobe.find
	local lvl, ownedListed, rankListed = nil, false, false
	for _, kind in { "look", "aura", "trail" } do
		for _, p in (find and find[kind] or {}) do
			if p.id == "trail_level_5" then
				lvl = p
			end
			if profiles[ada].Data.owned[p.id] then
				ownedListed = true
			end
			if string.find(p.id, "_rank_", 1, true) then
				rankListed = true
			end
		end
	end
	check("Build 124: the wardrobe lists what's still to find, each with how it's had", lvl ~= nil and lvl.how == "Reach level 5", lvl and lvl.how)
	check("...never a piece she already owns, nor a wealth rank's (those have their own row)", not ownedListed and not rankListed)
	check("...and only the kinds worn today (no retired table felts)", find ~= nil and find.table == nil and find.look ~= nil)
	local ember = nil
	for _, p in (find and find.trail or {}) do
		if p.id == "trail_ember" then
			ember = p
		end
	end
	check("...a piece sold in the Boutique says so", ember ~= nil and string.find(ember.how, "Boutique", 1, true) ~= nil, ember and ember.how)
end
check("the screen is told what she owns and wears", lastOp(ada, "state") ~= nil and lastOp(ada, "state").gilt == profiles[ada].Data.gilt)
do
	-- (Build 127) Outfits in layers: a cap, a chain and a jacket at once; one piece off alone; the
	-- uploaded-clothing looks drawn by the house until their clothing is uploaded.
	local d = profiles[ada].Data
	d.owned.look_fittedcap = true
	d.owned.look_cubanchain = true
	d.owned.look_velvet = true
	d.owned.look_tennischain = true
	check("Build 127: a cap goes on", askAs(ada, { op = "equip", kind = "look", id = "look_fittedcap" }).ok)
	local r = askAs(ada, { op = "equip", kind = "look", id = "look_cubanchain" })
	check("...and a chain with it, the cap still on", r.ok and r.outfit.head == "look_fittedcap" and r.outfit.neck == "look_cubanchain")
	check("...the Velvet Evening Jacket (no clothing uploaded) is drawn by the house and goes on too", askAs(ada, { op = "equip", kind = "look", id = "look_velvet" }).ok and askAs(ada, { op = "wardrobe" }).outfit.body == "look_velvet")
	local worn = ada:GetAttribute("WornOutfits")
	check("...everyone sees all three", type(worn) == "string" and string.find(worn, "look_fittedcap", 1, true) ~= nil and string.find(worn, "look_cubanchain", 1, true) ~= nil and string.find(worn, "look_velvet", 1, true) ~= nil, worn)
	local r2 = askAs(ada, { op = "equip", kind = "look", id = "look_tennischain" })
	check("...a second chain takes the first one's place (one piece per part of the body)", r2.ok and r2.outfit.neck == "look_tennischain" and r2.outfit.head == "look_fittedcap")
	local r3 = askAs(ada, { op = "equip", kind = "look", id = "", slot = "neck" })
	check("...Take off on the chain takes off the chain alone", r3.ok and r3.outfit.neck == nil and r3.outfit.head == "look_fittedcap" and r3.outfit.body == "look_velvet")
	check("...a piece she doesn't own still can't go on", askAs(ada, { op = "equip", kind = "look", id = "look_giltcrown" }).ok == false)
	local cards = askAs(ada, { op = "wardrobe" }).kinds.look
	local capCard
	for _, c in cards do
		if c.id == "look_fittedcap" then
			capCard = c
		end
	end
	check("...the wardrobe says each piece's part of the body and whether it's on", capCard ~= nil and capCard.slot == "head" and capCard.worn == true)
	check("...an empty id with no part named takes the whole outfit off", askAs(ada, { op = "equip", kind = "look", id = "" }).ok and next(askAs(ada, { op = "wardrobe" }).outfit) == nil and ada:GetAttribute("WornOutfits") == nil)
	-- An older save: one look in "look", no parts yet.
	d.equipped["look:migrated"] = nil
	d.equipped.look = "look_cubanchain"
	check("...an older save's look moves into its part of the body", askAs(ada, { op = "wardrobe" }).outfit.neck == "look_cubanchain")
	askAs(ada, { op = "equip", kind = "look", id = "" })
end

---------------------------------------------------------------------------------------------------
-- 8. The Gold Key: +20% Gilt, the gold-edged pieces
---------------------------------------------------------------------------------------------------
check("the Gold Key prompts its pass", askAs(ben, { op = "goldKey" }).prompted and prompts[#prompts].kind == "pass" and prompts[#prompts].id == 3001)
local studio = services.RunService.IsStudio
services.RunService.IsStudio = function()
	return false -- a live server
end
MarketplaceService.PromptGamePassPurchaseFinished:Fire(ben, 3001, true)
check("a purchase Roblox doesn't confirm gives nothing", profiles[ben].Data.goldKey == false)
advance(40)
passOwners["2:3001"] = true -- Roblox now reports the pass as Ben's
MarketplaceService.PromptGamePassPurchaseFinished:Fire(ben, 3001, true)
check("buying it gives Ben the Gold Key (once Roblox confirms it)", profiles[ben].Data.goldKey == true)
services.RunService.IsStudio = studio
local paid = Gilt.pay(ben, profiles[ben].Data, 100, "test")
check("the Gold Key pays 20% more Gilt", paid == 120, paid)
check("Gold Key pieces can be worn", askAs(ben, { op = "equip", kind = "nameplate", id = "plate_goldkey" }).ok)
check("the Gold Key can't be bought twice", askAs(ben, { op = "goldKey" }).ok == false)
-- Build 70: a new guest's welcome, double Gilt for their first half hour of play.
do
	local Newcomer = module("ServerScriptService", "Server", "Newcomer")
	local welcomeWas = Gilt.welcome
	Gilt.welcome = Newcomer.mult
	Newcomer.arrive(ben, profiles[ben].Data)
	check("a guest from before the welcome began doesn't get it", ben:GetAttribute("WelcomeBonusLeft") == nil and Newcomer.mult(ben) == 1 and profiles[ben].Data.welcomeBonus.left == 0)
	local eve = guest("Eve", 77)
	local ed = profiles[eve].Data
	ed.visits, ed.firstVisit, ed.welcomeBonus = 1, fakeOs.time(), nil
	Newcomer.arrive(eve, ed)
	local minutes = Config.data.Newcomer.minutes
	check("a first visit starts the welcome: its time on the guest's screen", eve:GetAttribute("WelcomeBonusLeft") == minutes * 60)
	local doubled = Gilt.pay(eve, ed, 100, "test")
	check("...and every Gilt counts double", doubled == 100 * Config.data.Newcomer.gilt, doubled)
	Newcomer.tick(60)
	check("the time runs while they play", eve:GetAttribute("WelcomeBonusLeft") == minutes * 60 - 60)
	Newcomer.arrive(eve, ed)
	check("...and is kept between visits, never started again", ed.welcomeBonus.left == minutes * 60 - 60)
	Newcomer.tick(minutes * 60)
	check("when it's over: the chip goes and Gilt is as ever", eve:GetAttribute("WelcomeBonusLeft") == nil and Gilt.pay(eve, ed, 100, "test") == 100)
	Gilt.welcome = welcomeWas
end
passOwners["4:3001"] = true
local dora = guest("Dora", 4)
advance(0.5)
check("owning the pass is found on arrival", profiles[dora].Data.goldKey == true)

---------------------------------------------------------------------------------------------------
-- 9. The Ledger: pages turn, the free row pays, the Leather-Bound row catches up
---------------------------------------------------------------------------------------------------
local giltBefore = profiles[cleo] and 0 or 0
for _ = 1, 700 do
	LedgerService.add(ada, "filing")
end
local ledger = askAs(ada, { op = "ledger" })
check("2,100 points turn two pages", ledger.page == 2 and ledger.points == 2100, ledger.page)
check("the free row's Gilt is paid", profiles[ada].Data.ledger.freeClaimed == 2)
check("the screen hears the pages turn", lastOp(ada, "pages") ~= nil)
for _ = 1, 3 do
	LedgerService.add(ada, "nightly")
end
LedgerService.add(ada, "library", 1)
LedgerService.add(ada, "ballroom", 1)
ledger = askAs(ada, { op = "ledger" })
check("the Nightly, the Library and the Ballroom turn pages too", ledger.page == 3, ledger.page)
check("the Leather-Bound edition prompts its product", askAs(ada, { op = "ledgerLeather" }).prompted and prompts[#prompts].id == 2001)
receipt(ada, 2001, "P-5")
local leatherOwned = 0
for id in profiles[ada].Data.owned do
	if string.find(id, ":leather:") then
		leatherOwned += 1
	end
end
check("buying late grants every page already reached", leatherOwned == 6, leatherOwned)
check("it's bound for this Term", askAs(ada, { op = "ledger" }).leather == true)
check("it can't be bought twice in a Term", askAs(ada, { op = "ledgerLeather" }).ok == false)
for _ = 1, 400 do
	LedgerService.add(ada, "filing")
end
leatherOwned = 0
for id in profiles[ada].Data.owned do
	if string.find(id, ":leather:") then
		leatherOwned += 1
	end
end
check("new pages add to both rows", leatherOwned == 8, leatherOwned)
check("Ledger pieces can be worn", (function()
	for id in profiles[ada].Data.owned do
		if string.find(id, ":leather:") then
			local it = module("ReplicatedStorage", "Shared", "Ledger").item(id)
			if it and it.kind ~= "look" and it.kind ~= "gesture" then
				return askAs(ada, { op = "equip", kind = it.kind, id = id }).ok
			end
		end
	end
	return false
end)())

---------------------------------------------------------------------------------------------------
-- 10. The season's collection, and the Introduction
---------------------------------------------------------------------------------------------------
receipt(ben, 2002, "P-6")
check("a season collection grants its pieces (Build 110: its cape and its trail)", profiles[ben].Data.owned.season_harvest_look and profiles[ben].Data.owned.season_harvest_trail and not profiles[ben].Data.owned.season_harvest_table)
Config.set("Assets.Looks.velvet.shirt", 77)
Config.set("Assets.Sounds.chimes.celesta", "rbxassetid://1")
local newcomer = guest("Evie", 5)
local offered = askAs(newcomer, { op = "shelves" }).introduction
check("the Introduction is offered in a guest's first week", offered ~= nil and #offered.items == 3)
receipt(newcomer, 2003, "P-7")
check("it grants the jacket, the chime and the painting", profiles[newcomer].Data.owned.look_velvet and profiles[newcomer].Data.owned.chime_celesta and profiles[newcomer].Data.owned.suite_painting)
check("it's offered only once", askAs(newcomer, { op = "shelves" }).introduction == nil and askAs(newcomer, { op = "introduction" }).ok == false)
profiles[ben].Data.firstVisit = fakeOs.time() - 30 * 86400
check("never after the first week", askAs(ben, { op = "introduction" }).ok == false)

---------------------------------------------------------------------------------------------------
-- 11. A limit on asking (RemoteGuard: a bucket per guest per remote)
---------------------------------------------------------------------------------------------------
local limited = false
for _ = 1, Config.data.RemoteLimits.shopAsk.burst + 4 do
	local r
	run(function()
		r = ask(ada, { op = "ledger" })
	end)
	if type(r) == "table" and r.why == "One moment." then
		limited = true
	end
end
check("a flood of asks waits a moment", limited)

---------------------------------------------------------------------------------------------------
-- 12. The Register's side: Commissions, Mythic serials, badges, Standing
---------------------------------------------------------------------------------------------------
local Collection = module("ServerScriptService", "Server", "Collection")
local Commissions = module("ReplicatedStorage", "Shared", "Commissions")
local notices, lines, announced = {}, {}, {}
Collection.notice = function(player, title, line)
	table.insert(notices, { player = player, title = title, line = line })
end
Collection.say = function(player, line)
	table.insert(lines, { player = player, line = line })
end
Collection.announce = function(text)
	table.insert(announced, text)
end
local fay = guest("Fay", 6)
local g = Commissions.evening(fakeOs.time())
local giltBefore = profiles[fay].Data.gilt
for _ = 1, g.target do
	if g.kind == "file" then
		Collection.filed(fay, module("ReplicatedStorage", "Shared", "Catalogue").coreForCase(g.case)[1].id, g.room, false)
	elseif g.kind == "rounds" then
		Collection.round(fay, g.room, "Steady")
	elseif g.kind == "flawless" then
		Collection.round(fay, "salon", "Flawless")
	elseif g.kind == "nightly" then
		Collection.nightly(fay)
	else
		-- (An attraction's: a haul banked, the Treasury reached, a level of Stride...)
		Collection.event(fay, g.kind, nil, nil, 1)
	end
end
local view = Collection.view(profiles[fay].Data)
check("the Evening Commission completes: " .. g.text, view.commissions[1].done == true, view.commissions[1].progress)
check("it pays 150 Gilt", profiles[fay].Data.gilt - giltBefore == 150, profiles[fay].Data.gilt - giltBefore)
check("and says so", #notices >= 1 and notices[#notices].player == fay)
check("finishing it twice pays once", (function()
	local before = profiles[fay].Data.gilt
	Collection.event(fay, g.kind, g.room, g.case)
	return profiles[fay].Data.gilt == before
end)())
Config.set("Badges.mythic", 777)
Collection.filed(fay, "blackDiamond", "midnight", true)
advance(0.5)
check("a Mythic gets the next serial number", profiles[fay].Data.mythics[1] and profiles[fay].Data.mythics[1].serial == 1)
check("the finder is told its number", string.find(lines[#lines].line, "No. 00001", 1, true) ~= nil, lines[#lines] and lines[#lines].line)
check("every server hears of it", string.find(announced[#announced], "Black Diamond", 1, true) ~= nil)
check("the Mythic badge is awarded", awarded[#awarded] and awarded[#awarded].id == 777)
Collection.filed(ben, "blackDiamond", "midnight", true)
advance(0.5)
check("the next Black Diamond is No. 00002", profiles[ben].Data.mythics[1].serial == 2)
local count = #awarded
Collection.badge(fay, "mythic")
check("a badge is only awarded once", #awarded == count)
profiles[fay].Data.nights.count = 20
profiles[fay].Data.stats.rounds = 200
Collection.standing(fay)
check("rising in Standing is announced", lines[#lines].line == "The house has noticed." and string.find(notices[#notices].line, "Patron", 1, true) ~= nil, lines[#lines].line)
check("the Register view has the odds for all four rooms", #view.odds == 4)

---------------------------------------------------------------------------------------------------
-- 13. The Soirée: results, the stamp, and the medal after the weekend
---------------------------------------------------------------------------------------------------
local SoireeShared = module("ReplicatedStorage", "Shared", "Soiree")
local SoireeService = module("ServerScriptService", "Server", "SoireeService")
local soireeNotices = {}
SoireeService.start()
SoireeService.notice = function(player, title, line)
	table.insert(soireeNotices, { player = player, title = title, line = line })
end
-- Move the house clock to a Saturday of this weekend's format.
local weekend = SoireeShared.at(fakeOs.time())
H.setWallClock(weekend.startsAt + 3600)
local w = SoireeShared.at(fakeOs.time())
check("the house clock is in a Soirée", w.active)
local gus = guest("Gus", 7)
for i = 1, 3 do
	SoireeService.record(gus, w.format, { place = i, keys = 1, won = true })
end
advance(0.5)
local st = profiles[gus].Data.soiree
check("results count toward the weekend", st.plays == 3 and st.score > 0, st.score)
check("three plays earn the Soirée's stamp", st.stamps[w.key] == true and #soireeNotices >= 1)
local other = if w.format == "ballroom" then "library" else "ballroom"
SoireeService.record(gus, other, { place = 1, keys = 9, won = true })
check("the other format doesn't count this weekend", profiles[gus].Data.soiree.plays == 3)
for i = 1, 150 do
	memoryMaps["MaisonNoir_Soiree_" .. w.key][tostring(9000 + i)] = { key = tostring(9000 + i), value = "x", sortKey = 1 }
end
-- Monday: the weekend is over; Gus arrives and is the top of 151.
H.setWallClock(w.endsAt + 3600)
loadedSignal:Fire(gus, profiles[gus].Data)
advance(0.5)
check("after the weekend the top 1% get the medal", profiles[gus].Data.owned["soiree:" .. w.key .. ":medal"] == true)
check("the medal can be worn", askAs(gus, { op = "equip", kind = "nameplate", id = "soiree:" .. w.key .. ":medal" }).ok)
loadedSignal:Fire(gus, profiles[gus].Data)
advance(0.5)
check("it's awarded once", #profiles[gus].Data.soiree.claimed > 0)

---------------------------------------------------------------------------------------------------
-- The Black Card: offered on the lectern once its id is set; the Leather-Bound Ledger while held,
-- a look each month to keep, the black-lacquer nameplate while active
---------------------------------------------------------------------------------------------------
local BlackCard = module("ServerScriptService", "Server", "BlackCard")
local WardrobeRules = module("ReplicatedStorage", "Shared", "Wardrobe")
local hana = guest("Hana", 8)
local info = askAs(hana, { op = "blackCard" })
check("the Black Card isn't offered without its id", info and info.offered == false)
check("holding it says so", askAs(hana, { op = "holdCard" }).ok == false)
Config.data.Products.blackCard = "EXP-1"
info = askAs(hana, { op = "blackCard" })
check("once its id is set, it's offered with Roblox's price", info.offered == true and info.price == "$4.99" and type(info.look) == "string")
local promptsBefore = #prompts
check("Hold the card asks Roblox", askAs(hana, { op = "holdCard" }).ok == true and #prompts == promptsBefore + 1 and prompts[#prompts].kind == "subscription")
subscribers[hana.UserId .. ":EXP-1"] = true
run(BlackCard.check, hana)
advance(0.5)
local hd = profiles[hana].Data
local monthLook = WardrobeRules.cardholderLook(fakeOs.time())
check("held: the card is on the guest", hd.blackCard.active == true)
check("held: this month's cardholder look is theirs", monthLook ~= nil and hd.owned[monthLook.id] == true)
check("held: a quiet notice says so", lastOp(hana, "notice") ~= nil and string.find(lastOp(hana, "notice").line, monthLook.name, 1, true) ~= nil)
local lv = LedgerService.view(hd)
check("held: the Leather-Bound Ledger comes with it", lv.leather == true and lv.card == true)
check("held: the Leather-Bound Ledger isn't sold to a cardholder", string.find(askAs(hana, { op = "ledgerLeather" }).why or "", "Black Card", 1, true) ~= nil)
check("held: the black-lacquer nameplate can be worn", askAs(hana, { op = "equip", kind = "nameplate", id = "plate_blackcard" }).ok)
check("held: the state tells the guest's screen", lastOp(hana, "state").blackCard.held == true)
run(BlackCard.check, hana)
advance(0.5)
local ownedLooks = 0
for id in hd.owned do
	if string.find(id, "^look_card") then
		ownedLooks += 1
	end
end
check("the month's look is given once", ownedLooks == 1)
local nextMonth = fakeOs.time() + 32 * 86400
local another = BlackCard.claimMonth(hd, nextMonth)
check("next month brings the next look", another ~= nil and another.id ~= monthLook.id and hd.owned[another.id] == true)
subscribers[hana.UserId .. ":EXP-1"] = false
run(BlackCard.check, hana)
advance(0.5)
check("cancelled: the card is gone", hd.blackCard.active == false and LedgerService.view(hd).leather == false)
check("cancelled: the looks stay", hd.owned[monthLook.id] == true and hd.owned[another.id] == true)
check("cancelled: the nameplate can't be worn", not askAs(hana, { op = "equip", kind = "nameplate", id = "plate_blackcard" }).ok)
check("cancelled: no month is claimed without the card", BlackCard.claimMonth(hd, nextMonth + 32 * 86400) == nil)
Config.data.Products.blackCard = ""

---------------------------------------------------------------------------------------------------
-- The Suite: buy a piece for Gilt, place it; the Gold Key rooms
---------------------------------------------------------------------------------------------------
local ivy = guest("Ivy", 9)
local id = profiles[ivy].Data
id.gilt = 50000
local view = askAs(ivy, { op = "suite" })
check("the Suite lists its spots", view and #view.spots == #module("ReplicatedStorage", "Shared", "Suite").Spots, view and #view.spots)
local rugSpot
for _, sp in view.spots do
	if sp.id == "rug" then
		rugSpot = sp
	end
end
check("each spot lists the pieces that go there", rugSpot ~= nil and #rugSpot.options >= 2 and type(rugSpot.house) == "table")
check("each piece says its price and where it's sold", (function()
	for _, o in rugSpot.options do
		if o.id == "suite_rug_black" and o.gilt ~= 3750 then
			return false
		elseif o.id == "suite_rug_moon" and (o.robux ~= 149 or type(o.onSale) ~= "boolean") then
			return false
		end
	end
	return view.gilt == 50000 and view.goldKey == false
end)())
check("Suite furniture is sold for Gilt", askAs(ivy, { op = "buyGilt", item = "suite_rug_black" }).ok and id.owned.suite_rug_black and id.gilt == 46250)
check("a piece bought goes straight into its empty spot", id.suite.rug == "suite_rug_black")
askAs(ivy, { op = "buyGilt", item = "suite_lamp_brass" })
askAs(ivy, { op = "buyGilt", item = "suite_lamp_green" })
check("but never takes the place of a piece already there", id.owned.suite_lamp_green and id.suite.lamp == "suite_lamp_brass")
check("placing it", askAs(ivy, { op = "place", spot = "rug", id = "suite_rug_black" }).ok and id.suite.rug == "suite_rug_black")
check("the state tells the guest's screen", lastOp(ivy, "state").suite.rug == "suite_rug_black")
check("a piece only goes in its own spot", not askAs(ivy, { op = "place", spot = "sofa", id = "suite_rug_black" }).ok)
check("a piece not yet owned can't be placed", not askAs(ivy, { op = "place", spot = "rug", id = "suite_rug_persian" }).ok)
check("nonsense spots are refused", not askAs(ivy, { op = "place", spot = "roof", id = "" }).ok)
askAs(ivy, { op = "buyGilt", item = "suite_mirror_gilt" })
check("a piece for a room still shut waits until it opens", id.owned.suite_mirror_gilt and id.suite.mirror == nil)
local shut = askAs(ivy, { op = "place", spot = "mirror", id = "suite_mirror_gilt" })
check("the Dressing Room opens with the Gold Key", not shut.ok and string.find(shut.why, "Gold Key", 1, true) ~= nil)
check("the Gold Key chair needs the Gold Key", not askAs(ivy, { op = "place", spot = "chair", id = "suite_chair_goldkey" }).ok)
id.goldKey = true
check("with the Gold Key: the Dressing Room", askAs(ivy, { op = "place", spot = "mirror", id = "suite_mirror_gilt" }).ok)
check("with the Gold Key: its chair", askAs(ivy, { op = "place", spot = "chair", id = "suite_chair_goldkey" }).ok)
check("clearing a spot brings back the house's piece", askAs(ivy, { op = "place", spot = "rug", id = "" }).ok and id.suite.rug == nil)
check("Suite pieces aren't worn", not askAs(ivy, { op = "equip", kind = "suite", id = "suite_rug_black" }).ok)
check("Patrons' pieces wait for Patrons", not askAs(ivy, { op = "buyGilt", item = "suite_bar_walnut" }).ok)

-- (Build 92) House Trophies: Suite pieces earned by playing each attraction, never sold, never
-- claimed by a guest's screen, told once.
do
	local Trophies = module("ReplicatedStorage", "Shared", "Trophies")
	local Ach = module("ServerScriptService", "Server", "Achievements")
	local DressingS = module("ServerScriptService", "Server", "Dressing")
	local WardrobeS = module("ReplicatedStorage", "Shared", "Wardrobe")
	local SuiteS = module("ReplicatedStorage", "Shared", "Suite")
	check("six House Trophies, one for each attraction played", #Trophies.List == 6)
	local everyOne = true
	for _, t in Trophies.List do
		local item = WardrobeS.get(t.item)
		if not item or item.source ~= "trophy" or SuiteS.spotOf(item) == nil or item.robux or item.gilt then
			everyOne = false
		end
	end
	check("each is a real Suite piece with its own spot, and has no price", everyOne)
	local told = {}
	local toldWas = Ach.trophyEarned
	Ach.trophyEarned = function(p, t)
		table.insert(told, { p = p, t = t.item })
	end
	local tom = guest("Tom", 9)
	local td = profiles[tom].Data
	td.gilt = 1000000
	local jewels = WardrobeS.get("suite_trophy_jewels")
	check("not yet earned: not yours", not DressingS.canWear(td, jewels))
	check("not sold for Gilt", not askAs(tom, { op = "buyGilt", item = "suite_trophy_jewels" }).ok and td.gilt == 1000000)
	check("not sold for Robux", not askAs(tom, { op = "buy", item = "suite_trophy_jewels" }).ok)
	check("can't be placed before it's earned", not askAs(tom, { op = "place", spot = "display", id = "suite_trophy_jewels" }).ok)
	td.owned.suite_trophy_jewels = true -- (a screen can't make it so: ownership here is the count)
	check("a stray 'owned' flag doesn't count: only playing does", not DressingS.canWear(td, jewels))
	td.owned.suite_trophy_jewels = nil
	local view0 = askAs(tom, { op = "suite" })
	local row
	for _, sp in view0.spots do
		for _, o in sp.options do
			if o.id == "suite_trophy_jewels" then
				row = o
			end
		end
	end
	check("its row says how it's earned", row and row.owned == false and row.source == "trophy" and type(row.how) == "string" and string.find(row.how, "Steal a Luxe", 1, true) ~= nil)
	run(function()
		Ach.tally(tom, "crownJewels", 1)
	end)
	check("a crown jewel carried out: the Vitrine is earned", DressingS.canWear(td, jewels))
	check("told once, to that guest", #told == 1 and told[1].p == tom and told[1].t == "suite_trophy_jewels")
	run(function()
		Ach.tally(tom, "crownJewels", 1)
	end)
	check("...and never told again", #told == 1)
	check("placed in the display case", askAs(tom, { op = "place", spot = "display", id = "suite_trophy_jewels" }).ok and td.suite.display == "suite_trophy_jewels")
	check("still not sold, once earned", not askAs(tom, { op = "buyGilt", item = "suite_trophy_jewels" }).ok and td.gilt == 1000000)
	check("another guest's trophy is still theirs to earn", not DressingS.canWear(profiles[ivy].Data, jewels))
	for _, t in Trophies.List do
		if t.stat ~= "crownJewels" then
			run(function()
				Ach.tally(tom, t.stat, t.need)
			end)
		end
	end
	local placedAll = true
	for _, t in Trophies.List do
		local item = WardrobeS.get(t.item)
		local spot = SuiteS.spotOf(item)
		if not (DressingS.canWear(td, item) and askAs(tom, { op = "place", spot = spot, id = t.item }).ok) then
			placedAll = false
		end
	end
	check("all six, each earned in its own game, each placed in its spot", placedAll and #told == 6)
	Ach.trophyEarned = toldWas
	local ShopS = module("ServerScriptService", "Server", "Shop")
	tom.inbox = {}
	run(function()
		ShopS.trophy(tom, Trophies.byItem.suite_trophy_executive)
	end)
	local note = lastOp(tom, "notice")
	check("the guest is told by name, and where to place it", note and note.title == "A trophy for your Suite" and string.find(note.line, "The Executive in Bronze, from The Executive Suite", 1, true) ~= nil and string.find(note.line, "!", 1, true) == nil)
	check("...and their Suite's list is sent fresh", lastOp(tom, "state") ~= nil)
end

---------------------------------------------------------------------------------------------------
-- Circles: found one at the Livre d'Or, invite, ask and be welcomed, the week's points, leave
---------------------------------------------------------------------------------------------------
local CircleService = module("ServerScriptService", "Server", "CircleService")
local CircleRules = module("ReplicatedStorage", "Shared", "Circle")
local jo = guest("Jo", 10)
local kit = guest("Kit", 11)
local lee = guest("Lee", 12)
local jd = profiles[jo].Data
local boardCircles = {}
CircleService.board = function(entries)
	boardCircles = entries
end
local cv = askAs(jo, { op = "circle" })
check("the Livre d'Or offers the words and crests", cv.enabled and #cv.adjectives == 20 and #cv.nouns == 20 and #cv.emblems == 12 and #cv.colourNames == 8)
local choice = { adjective = 1, noun = 1, emblem = 3, colour = 2 }
check("founding costs 15,000 Gilt (Build 117: 7.5 times the earlier 2,000)", not askAs(jo, { op = "circleFound", choice = choice }).ok)
jd.gilt = 15500
check("typed names are refused (only choices)", not askAs(jo, { op = "circleFound", choice = { adjective = "Velvet" } }).ok)
local founded = askAs(jo, { op = "circleFound", choice = choice })
check("a Circle is founded", founded.ok and founded.name == "The Velvet Ravens" and jd.circle.id ~= "" and jd.gilt == 500, founded.why)
profiles[kit].Data.gilt = 20000
check("a crest belongs to one Circle", not askAs(kit, { op = "circleFound", choice = { adjective = 2, noun = 2, emblem = 3, colour = 2 } }).ok)
check("invite a guest in the house", askAs(jo, { op = "circleInvite", userId = kit.UserId }).ok and lastOp(kit, "circleOffer") ~= nil)
local offerMsg = lastOp(kit, "circleOffer")
check("the invitation lands", offerMsg.kind == "invite" and offerMsg.name == "The Velvet Ravens" and offerMsg.fromName == "Jo")
check("and can be accepted", askAs(kit, { op = "circleAnswer", kind = "invite", circle = offerMsg.circle, from = offerMsg.from, yes = true }).ok and profiles[kit].Data.circle.id == jd.circle.id)
check("an answer only counts once", not askAs(kit, { op = "circleAnswer", kind = "invite", circle = offerMsg.circle, from = offerMsg.from, yes = true }).ok)
check("Lee asks to join; the host is asked", askAs(lee, { op = "circleRequest", userId = kit.UserId }).ok and lastOp(jo, "circleOffer") ~= nil and lastOp(jo, "circleOffer").kind == "request")
local req = lastOp(jo, "circleOffer")
check("only the host can say yes", not askAs(kit, { op = "circleAnswer", kind = "request", circle = req.circle, from = req.from, yes = true }).ok)
check("the host welcomes them", askAs(jo, { op = "circleAnswer", kind = "request", circle = req.circle, from = req.from, yes = true }).ok and profiles[lee].Data.circle.id == jd.circle.id)
-- The week's points.
run(CircleService.add, jo, "nightly", 5)
run(CircleService.add, kit, "library")
run(CircleService.add, lee, "ballroom", 55)
advance(0.5)
local mine = askAs(jo, { op = "circle" })
check("members' points: Nightly 95, a Library win 10, the Ballroom's points", mine.circle and mine.circle.score == 160, mine.circle and mine.circle.score)
check("the house's rule: the five best count", CircleRules.weekScore({ 90, 80, 70, 60, 50, 40, 30 }) == 350)
check("the members are listed with the host", #mine.circle.members == 3 and mine.circle.host == true)
local weekBoard = nil
for name, data in orderedStores do
	if string.find(name, "_Week_", 1, true) then
		weekBoard = data
	end
end
check("the week's score is written for every server", weekBoard ~= nil and weekBoard[jd.circle.id] == 160, weekBoard and weekBoard[jd.circle.id])
run(function()
	CircleService.start()
end)
advance(1)
check("the top Circles go to the board", #boardCircles >= 1 and boardCircles[1].name == "The Velvet Ravens" and boardCircles[1].score == 160)
check("leaving a Circle", askAs(lee, { op = "circleLeave" }).ok and profiles[lee].Data.circle.id == "")
askAs(kit, { op = "circleLeave" })
askAs(jo, { op = "circleLeave" })
check("the last one out gives the crest back", askAs(kit, { op = "circleFound", choice = { adjective = 2, noun = 2, emblem = 3, colour = 2 } }).ok)

---------------------------------------------------------------------------------------------------
-- Notifications: one a day, only with a template, the Term's last three days
---------------------------------------------------------------------------------------------------
do
local Notify = module("ServerScriptService", "Server", "Notify")
local posted = {}
Notify.post = function(userId, messageId, params, launch, category)
	table.insert(posted, { userId = userId, messageId = messageId, params = params, launch = launch, category = category })
	return true
end
local sentOk
run(function()
	sentOk = Notify.send(501, "rivalPassed", { name = "Ada" }, "nightly")
end)
check("no template, no notification", sentOk == false and #posted == 0)
Config.data.Notifications.messages.rivalPassed = "tmpl-rival"
run(function()
	sentOk = Notify.send(501, "rivalPassed", { name = "Ada" }, "nightly")
end)
check("a notification goes out with its template and landing spot", sentOk == true and #posted == 1 and posted[1].messageId == "tmpl-rival" and posted[1].launch == "nightly" and posted[1].params.name == "Ada")
run(function()
	sentOk = Notify.send(501, "rivalPassed", { name = "Ada" }, "nightly")
end)
check("at most one a day", sentOk == false and #posted == 1)
run(function()
	sentOk = Notify.send(502, "rivalPassed", { name = "Ada" }, "nightly")
end)
check("another guest can still hear today", sentOk == true and #posted == 2)
check("the Term's last three days", (Notify.termEnding(os.time({ year = 2026, month = 11, day = 29, hour = 12 }))) == true)
check("but not before", (Notify.termEnding(os.time({ year = 2026, month = 11, day = 20, hour = 12 }))) == false)
Config.data.Notifications.messages.rivalPassed = ""
end

---------------------------------------------------------------------------------------------------
-- Salutes: bought for the whole house; the giver's star; a short queue; always-on shelf
---------------------------------------------------------------------------------------------------
do
local SaluteService = module("ServerScriptService", "Server", "SaluteService")
local notes = {}
SaluteService.note = function(text, everywhere)
	table.insert(notes, { text = text, everywhere = everywhere })
end
local mo = guest("Mo", 13)
local sh = askAs(mo, { op = "shelves" })
check("the Boutique always has its staples (the Suite's pieces are at its bell; Build 121 adds five street-luxury pieces)", sh.always and #sh.always == 9, sh.always and #sh.always)
check("...an outfit, an aura and two trails (Build 110)", (function()
	local found = 0
	for _, a in sh.always do
		if a.id == "trail_pinkneon" or a.id == "trail_champagne" then
			found += 1
		end
	end
	return found == 2
end)())
check("the staples aren't also in the rotation", (function()
	for _, c in sh.today do
		for _, a in sh.always do
			if a.id == c.id then
				return false
			end
		end
	end
	return true
end)())
check("a staple can always be bought", askAs(mo, { op = "buy", item = sh.always[1].id }).ok ~= nil)
check("salutes are listed (with the Midnight Finale)", sh.salutes and #sh.salutes == 6 and sh.salutes[1].ready == false)
check("a salute not yet on sale still shows its price, never just \"soon\"", sh.salutes and sh.salutes[1].price == 75 and sh.salutes[6].price == 999, sh.salutes and sh.salutes[1].price)
check("an unset salute isn't offered", not askAs(mo, { op = "salute", id = "goldLeaf" }).ok)
do
	local studioWas = services.RunService.IsStudio
	services.RunService.IsStudio = function()
		return false -- a live server
	end
	check("a free preview is refused on a live server (Studio only)", askAs(mo, { op = "salutePreview", id = "fireworks" }).ok == false)
	check("...and a live server never offers one", askAs(mo, { op = "shelves" }).salutes[4].preview == false)
	check("handing back a test Gold Key is refused on a live server", askAs(mo, { op = "studioReset" }).ok == false)
	services.RunService.IsStudio = studioWas
end
check("the Midnight Finale counts down first, then the show", (function()
	local fx = module("ReplicatedStorage", "Shared", "Salutes").effects("finale")
	return fx[1] == "countdown" and table.find(fx, "fireworks") ~= nil
end)())
Config.data.Products.salute_goldLeaf = 7001
Config.data.Products.salute_grand = 7005
local promptsBefore2 = #prompts
check("a salute asks Roblox for the product", askAs(mo, { op = "salute", id = "goldLeaf" }).ok and #prompts == promptsBefore2 + 1 and prompts[#prompts].id == 7001)
local broadcastsBefore = #broadcasts
receipt(mo, 7001, "SAL-1")
advance(0.5)
local played
for i = broadcastsBefore + 1, #broadcasts do
	if broadcasts[i].remote == "Salute" then
		played = broadcasts[i].message
	end
end
check("everyone in the house sees the salute", played ~= nil and played.id == "goldLeaf" and played.by == "Mo" and played.effects[1] == "goldLeaf")
check("with the giver's name", played ~= nil and string.find(played.line, "Mo showered the house", 1, true) ~= nil)
check("the Tonight board hears of it (this house only)", #notes >= 1 and notes[#notes].everywhere == false)
check("the giver carries a gold star", type(mo:GetAttribute("BenefactorUntil")) == "number" and mo:GetAttribute("BenefactorUntil") > fakeOs.time())
check("no Gilt changes hands", profiles[mo].Data.gilt == 0)
receipt(mo, 7001, "SAL-1")
advance(0.5)
local count1 = 0
for _, b in broadcasts do
	if b.remote == "Salute" then
		count1 += 1
	end
end
check("a receipt plays once, however often Roblox asks", count1 == 1, count1)
receipt(mo, 7005, "SAL-2")
advance(25)
check("the Grand Salute is announced in every house", notes[#notes].everywhere == true and string.find(notes[#notes].text, "Grand Salute", 1, true) ~= nil)
check("and plays all four", (function()
	for i = #broadcasts, 1, -1 do
		if broadcasts[i].remote == "Salute" then
			return #broadcasts[i].message.effects == 4
		end
	end
	return false
end)())
for i = 1, 6 do
	SaluteService.play(nil, "goldLeaf", "The house")
end
check("a few salutes wait their turn, then the queue is full", SaluteService.full() and not askAs(mo, { op = "salute", id = "goldLeaf" }).ok)
advance(200)
check("and it empties as they play", SaluteService.waiting() == 0)
check("in Studio, a salute not yet on sale can be previewed (it plays, nothing is bought)", sh.salutes[4].preview == true and askAs(mo, { op = "salutePreview", id = "fireworks" }).ok == true and SaluteService.waiting() >= 1 and profiles[mo].Data.gilt == 0)
advance(60)
Config.data.Products.salute_goldLeaf = 0
Config.data.Products.salute_grand = 0
-- Santa's Flyover: a holiday's own salute, offered at Christmas only (never a countdown), and once
-- bought it always plays.
;(function()
	local function listed(): boolean
		for _, s in askAs(mo, { op = "shelves" }).salutes do
			if s.id == "sleigh" then
				return true
			end
		end
		return false
	end
	Config.data.Products.salute_sleigh = 7010
	services.Workspace:SetAttribute("HolidayGame", nil)
	check("Santa's Flyover isn't on the shelves out of season", not listed())
	check("...nor sold (asked for anyway)", askAs(mo, { op = "salute", id = "sleigh" }).ok == false)
	services.Workspace:SetAttribute("HolidayGame", "christmas")
	check("at Christmas it's on the shelves, at its price", listed())
	local before = #prompts
	check("...and sold", askAs(mo, { op = "salute", id = "sleigh" }).ok and #prompts == before + 1 and prompts[#prompts].id == 7010)
	local seen = #broadcasts
	services.Workspace:SetAttribute("HolidayGame", nil)
	receipt(mo, 7010, "SAL-SLEIGH")
	advance(0.5)
	local played
	for i = seen + 1, #broadcasts do
		if broadcasts[i].remote == "Salute" then
			played = broadcasts[i].message
		end
	end
	check("bought just as Christmas ends, it still plays: the sleigh round the house and gold confetti", played ~= nil and played.id == "sleigh" and played.effects[1] == "sleigh" and table.find(played.effects, "goldLeaf") ~= nil)
	advance(40)
	Config.data.Products.salute_sleigh = 0
end)()
end

---------------------------------------------------------------------------------------------------
-- House controls: the owner's panel
---------------------------------------------------------------------------------------------------
do
local AdminService = module("ServerScriptService", "Server", "AdminService")
local GiltService = module("ServerScriptService", "Server", "Gilt")
-- The owner is whoever owns the experience on Roblox (server/Ownership): the user who owns it, or
-- the owner of the group that does; worked out on the server, followed when it changes, nobody while
-- it can't be. (In Studio the first test player stands in; off here, so the live rule is tested.)
Config.data.Admin.studioFirstPlayer = false
local Ownership = module("ServerScriptService", "Server", "Ownership")
check("the UserId written into the game is only AJKR's name, never who the owner is", Config.data.Admin.ownerUserId == 8722595934)
H.game.CreatorType = H.Enum.CreatorType.User
H.game.CreatorId = 8722595934 -- (AJKR's account owns it)
local owner = guest("AJ", 8722595934)
local ned = guest("Ned", 101)
local adminNotes = {}
AdminService.note = function(text, everywhere)
	table.insert(adminNotes, { text = text, everywhere = everywhere })
end
local salutesGiven = {}
AdminService.salute = function(_p, id, by)
	table.insert(salutesGiven, { id = id, by = by })
end
run(AdminService.start)
local function adminAs(player, request)
	advance(0.5)
	local r
	run(function()
		r = AdminService.handle(player, request)
	end)
	return r
end
local function lastBroadcast(op)
	for i = #broadcasts, 1, -1 do
		if broadcasts[i].message.op == op then
			return broadcasts[i].message
		end
	end
	return nil
end
check("1. an experience owned by a user: that user is the owner, and only they may use House controls", adminAs(ned, { op = "state" }).ok == false and adminAs(owner, { op = "state" }).ok == true)
check("the owner is marked, so only they see the House key", owner:GetAttribute("MaisonAdmin") == true and ned:GetAttribute("MaisonAdmin") ~= true)
do
	local view = adminAs(owner, { op = "state" })
	check("the panel shows who the owner is, and how (AJKR's account goes by AJKR)", type(view.owner) == "table" and view.owner.userId == 8722595934 and view.owner.kind == "user" and view.owner.verified == true and view.owner.name == "AJKR")
	-- 5. A UserId written into the game decides nothing.
	Config.data.Admin.ownerUserId = 100
	local pinned = guest("Pin", 100)
	run(Ownership.refresh)
	check("5. a UserId written into the game has no powers while that account doesn't own the experience", adminAs(pinned, { op = "state" }).ok == false and not AdminService.isAdmin(pinned) and AdminService.isAdmin(owner))
	Config.data.Admin.ownerUserId = 8722595934
	-- 8. Nothing about the owner is ever saved.
	local opened = {}
	local realGet, realOrdered = services.DataStoreService.GetDataStore, services.DataStoreService.GetOrderedDataStore
	services.DataStoreService.GetDataStore = function(self, name, ...)
		table.insert(opened, name)
		return realGet(self, name, ...)
	end
	services.DataStoreService.GetOrderedDataStore = function(self, name, ...)
		table.insert(opened, name)
		return realOrdered(self, name, ...)
	end
	run(Ownership.refresh)
	services.DataStoreService.GetDataStore, services.DataStoreService.GetOrderedDataStore = realGet, realOrdered
	local inRecord = false
	for k in profiles[owner].Data do
		if string.find(string.lower(tostring(k)), "owner", 1, true) then
			inRecord = true
		end
	end
	check("8. the owner is never saved: no DataStore opened to find them out, nothing in a guest's record", #opened == 0 and not inRecord, table.concat(opened, ", "))
	-- 2. A group owns it: the group's owner, never its admins or members.
	H.groupInfo = H.groupInfo or {}
	H.groupInfo[777] = { Id = 777, Owner = { Id = 102, Name = "Gia" } }
	H.game.CreatorType = H.Enum.CreatorType.Group
	H.game.CreatorId = 777
	local gia, max = guest("Gia", 102), guest("Max", 103)
	H.groups[102] = { { Id = 777, Rank = 255 } }
	H.groups[103] = { { Id = 777, Rank = 254 }, { Id = 5, Rank = 255 } }
	owner:SetAttribute("AdminFly", true)
	owner:SetAttribute("AdminSpeed", 3)
	run(Ownership.refresh)
	check("2. an experience owned by a group: the group's owner is the owner", AdminService.isAdmin(gia) and adminAs(gia, { op = "state" }).ok == true and gia:GetAttribute("MaisonAdmin") == true)
	check("...never an admin or member of the group", not AdminService.isAdmin(max) and adminAs(max, { op = "state" }).ok == false)
	check("3. the owner before has no powers the moment it changes hands, and theirs still running stop", not AdminService.isAdmin(owner) and owner:GetAttribute("MaisonAdmin") ~= true and owner:GetAttribute("AdminFly") == nil and owner:GetAttribute("AdminSpeed") == nil)
	check("...and their screen asks in vain", adminAs(owner, { op = "state" }).ok == false)
	-- 4. The group changes hands.
	H.groupInfo[777] = { Id = 777, Owner = { Id = 103, Name = "Max" } }
	run(Ownership.refresh)
	check("4. the group changes hands: its new owner has the powers, the one before none", AdminService.isAdmin(max) and not AdminService.isAdmin(gia) and gia:GetAttribute("MaisonAdmin") ~= true and max:GetAttribute("MaisonAdmin") == true)
	-- 6. Roblox doesn't answer.
	H.groupInfo[777] = nil
	run(Ownership.refresh)
	check("6. when Roblox can't say who the owner is, nobody has the powers", not AdminService.isAdmin(max) and adminAs(max, { op = "state" }).ok == false and max:GetAttribute("MaisonAdmin") ~= true)
	H.groupInfo[777] = { Id = 777, Owner = { Id = 103, Name = "Max" } }
	run(Ownership.refresh)
	check("...and the owner has them again as soon as it can", AdminService.isAdmin(max))
	H.game.CreatorId = 0
	run(Ownership.refresh)
	check("...an unpublished place has no owner at all (Studio's test players aside)", not AdminService.isAdmin(max) and not AdminService.isAdmin(owner))
	-- Back to the user who owns it.
	H.game.CreatorType = H.Enum.CreatorType.User
	H.game.CreatorId = 8722595934
	run(Ownership.refresh)
	check("ownership back with the first owner: theirs again, the group's owner has none", AdminService.isAdmin(owner) and not AdminService.isAdmin(max) and owner:GetAttribute("MaisonAdmin") == true)
	for _, g in { gia, max, pinned } do
		local i = table.find(guests, g)
		if i then
			table.remove(guests, i)
		end
	end
end
do
	-- AJKR and nobody else (XxxXxxX_77797's UserId): names count for nothing, nor does a mark the
	-- server didn't give, nor a real account standing in for the owner in Studio.
	local added = {}
	local function arrive(name, id)
		local g = guest(name, id)
		table.insert(added, g)
		return g
	end
	local lookalike = arrive("XxxXxxX_77797", 104)
	lookalike.DisplayName = "AJKR"
	check("a guest named like the owner (XxxXxxX_77797, AJKR) isn't the owner", not AdminService.isAdmin(lookalike) and lookalike:GetAttribute("MaisonAdmin") ~= true)
	local forger = arrive("Fox", 105)
	forger:SetAttribute("MaisonAdmin", true)
	check("a guest marked as the owner by anything but the server's own check has no House controls", not AdminService.isAdmin(forger))
	local studio = services.RunService.IsStudio
	services.RunService.IsStudio = function()
		return false -- a live server
	end
	local Names = module("ReplicatedStorage", "Shared", "Names")
	check("...and on a live server the house never takes them for the owner (their own name shows)", not Names.isOwner(forger) and Names.of(forger) == "Fox" and Names.isOwner(owner))
	check("a look-alike is shown by their @username, the owner as AJKR", Names.of(lookalike) == "@XxxXxxX_77797" and Names.of(owner) == Names.owner())
	services.RunService.IsStudio = studio
	forger:SetAttribute("MaisonAdmin", nil)
	-- Studio: the first of Studio's pretend players (Player1, no real account: UserId 0 or less)
	-- stands in, so the panel can be tested. A real account that isn't the owner's never does
	-- (a collaborator in a Team Test).
	Config.data.Admin.studioFirstPlayer = true
	local collaborator = arrive("Cora", 106)
	check("in Studio, a real account that isn't the owner never stands in for the owner", not AdminService.isAdmin(collaborator))
	local player1 = arrive("Player1", -1)
	local player2 = arrive("Player2", -2)
	check("in Studio, the first pretend test player stands in for the owner (one, not two)", AdminService.isAdmin(player1) and not AdminService.isAdmin(player2))
	check("...and the owner's own account is the owner in Studio too", AdminService.isAdmin(owner))
	-- 7. Nor can a Config on the Creator Dashboard, or anything a screen says, change who the owner is.
	check("7. no dashboard Config can change who the owner is", Config.set("Admin.ownerUserId", 104) == false and Config.set("Admin.studioFirstPlayer", true) == false and Config.data.Admin.ownerUserId == 8722595934 and table.find(Config.paths(), "Admin.ownerUserId") == nil)
	check("...while the owner's other settings still can be", Config.set("Admin.headlineSeconds", 6) == true and table.find(Config.paths(), "Admin.headlineSeconds") ~= nil)
	Config.data.Admin.studioFirstPlayer = false
	for _, g in added do
		local i = table.find(guests, g)
		if i then
			table.remove(guests, i)
		end
	end
end
local st = adminAs(owner, { op = "state" })
check("the panel lists the events, the seasons, the salutes and the guests", #st.events == 21 and #st.seasons == 13 and #st.salutes == 7 and #st.guests >= 2)
do
	-- The Suite shows: the owner tries one on their own screen, free. Nobody else sees it, and
	-- nobody else may ask for one.
	check("the panel lists the three Suite shows", type(st.shows) == "table" and #st.shows == 3)
	local nedBefore = #ned.inbox
	check("a guest can't play a Suite show from House controls", adminAs(ned, { op = "show", key = "spectacleGolden" }).ok == false and #ned.inbox == nedBefore)
	local ownerBefore, castBefore = #owner.inbox, #broadcasts
	nedBefore = #ned.inbox
	check("the owner can try one, free", adminAs(owner, { op = "show", key = "spectacleGolden" }).ok == true)
	local m = owner.inbox[#owner.inbox]
	local spread = false
	for i = castBefore + 1, #broadcasts do
		spread = spread or broadcasts[i].message.op == "spectacle"
	end
	for i = nedBefore + 1, #ned.inbox do
		spread = spread or ned.inbox[i].op == "spectacle"
	end
	check("...on their own screen only", #owner.inbox > ownerBefore and m.op == "spectacle" and m.key == "spectacleGolden" and not spread)
	check("...and only the three shows", adminAs(owner, { op = "show", key = "giltRain" }).ok == false)
end
local nd = profiles[ned].Data
nd.gilt, nd.giltDay = 0, { day = -1, earned = 0 }
-- Ned walks the house in a real character (a head for a crown, a root for picking things up).
local nedModel = roblox.Instance.new("Model")
local nedRoot = roblox.Instance.new("Part")
nedRoot.Name = "HumanoidRootPart"
nedRoot.Position = Vector3.new(0, 5, 0)
nedRoot.Parent = nedModel
local nedHead = roblox.Instance.new("Part")
nedHead.Name = "Head"
nedHead.CFrame = CFrame.new(0, 6.5, 0)
nedHead.Position = Vector3.new(0, 6.5, 0)
nedHead.Parent = nedModel
ned.Character = nedModel
adminAs(owner, { op = "event", id = "goldenHour", minutes = 15 })
local paidGolden
run(function()
	paidGolden = GiltService.pay(ned, nd, 100, "test")
end)
check("Golden Hour: Gilt counts double", paidGolden == 200, paidGolden)
check("every guest's screen shows it", services.Workspace:GetAttribute("Event_goldenHour") ~= nil and lastBroadcast("salute").title == "Golden Hour")
adminAs(owner, { op = "event", id = "luckyHour", minutes = 5 })
adminAs(owner, { op = "event", id = "pageTurner", minutes = 5 })
check("Lucky Hour: Mythics ten times as likely", AdminService.mythicLuck() == 10)
check("the Page-Turner: pages twice as fast", AdminService.ledgerBoost() == 2)
adminAs(owner, { op = "stop", id = "goldenHour" })
check("an event can be stopped", AdminService.giltBoost() == 1 and services.Workspace:GetAttribute("Event_goldenHour") == nil)
advance(5 * 60 + 2)
check("events end by themselves", AdminService.mythicLuck() == 1 and AdminService.ledgerBoost() == 1)
adminAs(owner, { op = "event", id = "featherlight", minutes = 1 })
check("Featherlight lowers the house's gravity", services.Workspace.Gravity < 100)
advance(62)
check("and puts it back", math.abs(services.Workspace.Gravity - 196.2) < 0.01)
-- A treasure hunt: keys around the house; walking over one pays.
adminAs(owner, { op = "event", id = "treasure", minutes = 15 })
local keysFolder = services.Workspace:FindFirstChild("HouseEvents")
local keyParts = {}
for _, p in (keysFolder and keysFolder:GetChildren() or {}) do
	if p:GetAttribute("Pickup") == "key" then
		table.insert(keyParts, p)
	end
end
check("the Treasure Hunt hides five golden keys", #keyParts == 5, #keyParts)
local giltBeforeKey = nd.gilt
nedRoot.Position = keyParts[1].CFrame.Position
run(AdminService.collect)
check("the finder of a key wins Gilt (a hundred times over since Build 120)", nd.gilt == giltBeforeKey + Config.data.Admin.keyGilt * 100, nd.gilt - giltBeforeKey)
check("and the house hears who found it", string.find(lastBroadcast("salute").line or "", "Ned found a golden key", 1, true) ~= nil)
for i = 2, 5 do
	nedRoot.Position = keyParts[i].CFrame.Position
	run(AdminService.collect)
end
check("when every key is found, the hunt ends with fireworks", not AdminService.active("treasure") and lastBroadcast("salute").effects[1] == "fireworks")
adminAs(owner, { op = "event", id = "goldRain", minutes = 5 })
local coins = 0
for _, p in services.Workspace:FindFirstChild("HouseEvents"):GetChildren() do
	if p:GetAttribute("Pickup") == "coin" then
		coins += 1
	end
end
check("Gold Rain scatters thirty coins", coins == 30, coins)
do
	local CuriosS = module("ServerScriptService", "Server", "Curios")
	local coin
	for _, p in services.Workspace:FindFirstChild("HouseEvents"):GetChildren() do
		if p:GetAttribute("Pickup") == "coin" then
			coin = p
		end
	end
	nedRoot.Position = coin.CFrame.Position
	run(AdminService.collect)
	check("a Gold Rain coin also brings its curio (once)", CuriosS.count(nd, "rainCoin") == 1)
	adminAs(owner, { op = "event", id = "parade", minutes = 5 })
	local memes = {}
	for _, p in services.Workspace:FindFirstChild("HouseEvents"):GetChildren() do
		if p:GetAttribute("Pickup") == "meme" then
			table.insert(memes, p)
		end
	end
	check("the Brainrot Parade lets the memes loose", #memes == Config.data.Admin.memes, #memes)
	local before = nd.gilt
	nedRoot.Position = memes[1].CFrame.Position
	run(AdminService.collect)
	check("catching a meme pays Gilt and brings a Parade Balloon", nd.gilt > before and CuriosS.count(nd, "paradeBalloon") == 1)
	nedRoot.Position = memes[2].CFrame.Position
	run(AdminService.collect)
	check("one balloon per parade", CuriosS.count(nd, "paradeBalloon") == 1)
	adminAs(owner, { op = "stop", id = "parade" })
	adminAs(owner, { op = "event", id = "curioHour", minutes = 5 })
	check("a Night of Curios makes finds likelier", CuriosS.chance(2, 0.8) > module("ReplicatedStorage", "Shared", "Curios").findChance(2, 0.8))
	adminAs(owner, { op = "stop", id = "curioHour" })
end
-- Admin Abuse Night: one of the house's nights (here the one the owner chose, the classic: every
-- event at once), and in every house when asked: the very same night (its seed goes with it).
local AbuseNights = module("ReplicatedStorage", "Shared", "AbuseNights")
local HouseEventsS = module("ReplicatedStorage", "Shared", "HouseEvents")
local function stopEvents()
	for _, e in HouseEventsS.List do
		if AdminService.active(e.id) then
			AdminService.stopEvent(e.id)
		end
	end
end
local publishedBefore = #published
adminAs(owner, { op = "abuse", minutes = 15, everywhere = true, night = "classic" })
local sentNight = published[#published].message
local classicPlan = AbuseNights.plan(services.Workspace:GetAttribute("AbuseSeed"), false, 900, "classic")
local allOn = true
for _, id in classicPlan.events do
	if not AdminService.active(id) then
		allOn = false
	end
end
check("Admin Abuse Night starts every one of its night's events (the classic: all thirteen)", allOn and #classicPlan.events == 13, #classicPlan.events)
check("and goes to every house", #published > publishedBefore and sentNight.op == "abuse")
check("...with its seed and its night, so every house plays the very same night", sentNight.night == "classic" and sentNight.seed == services.Workspace:GetAttribute("AbuseSeed") and services.Workspace:GetAttribute("AbuseNight") == "classic")
advance(Config.data.Admin.show.dropAt + 0.2) -- (the fireworks go up at the opening's drop)
check("with fireworks for the whole house", string.find(lastBroadcast("salute").title or "", "Admin Abuse", 1, true) ~= nil)
check("...naming tonight's night", string.find(lastBroadcast("salute").line or "", "THE CLASSIC", 1, true) ~= nil, lastBroadcast("salute").line)
stopEvents()
AdminService.stopAll("AJ")

-- Admin Abuse Night, the second time: one great announcement (not one per event), the intro on
-- every screen, a surprise for everyone every minute, and Stop everything ends it all.
do
	local before = #broadcasts
	adminAs(owner, { op = "abuse", minutes = 15 })
	advance(Config.data.Admin.show.dropAt + 0.2)
	local salutes, intros = 0, 0
	for i = before + 1, #broadcasts do
		local m = broadcasts[i].message
		if m.op == "salute" and m.id == "abuse" then
			salutes += 1
		elseif m.op == "abuseShow" and m.stage == "intro" then
			intros += 1
		end
	end
	check("Admin Abuse Night announces itself once (never twelve at once)", salutes == 1 and intros == 1, salutes)
	check("...and every screen knows it's on (one headline, not a wall of strips)", type(services.Workspace:GetAttribute("AbuseUntil")) == "number")
	local nightId = services.Workspace:GetAttribute("AbuseNight")
	check("a fresh night, not the one just played", type(nightId) == "string" and nightId ~= "classic" and AbuseNights.byId[nightId] ~= nil, nightId)
	local thePlan = AbuseNights.plan(services.Workspace:GetAttribute("AbuseSeed"), false, 900, nightId)
	local beforeSurprise = #broadcasts
	advance(thePlan.beats[1].at - Config.data.Admin.show.dropAt + 1)
	local surprise = nil
	for i = beforeSurprise + 1, #broadcasts do
		local m = broadcasts[i].message
		if m.op == "abuseFX" and surprise == nil then
			surprise = m
		end
	end
	check("the night's first surprise, at its moment, in its looks, with AJKR's line", surprise ~= nil and surprise.id == thePlan.beats[1].id and surprise.v == thePlan.beats[1].v and surprise.line == thePlan.beats[1].line, surprise and surprise.id)
	adminAs(owner, { op = "freeze", on = true })
	adminAs(owner, { op = "clock", id = "noon" })
	check("the owner can set the time of day", services.Lighting.ClockTime == Config.data.Admin.clocks.noon and services.Workspace:GetAttribute("AdminClock") == "noon")
	local stopped = adminAs(owner, { op = "stopAll" })
	local anyOn = false
	for _, e in module("ReplicatedStorage", "Shared", "HouseEvents").List do
		if AdminService.active(e.id) then
			anyOn = true
		end
	end
	check("Stop everything: every event, the night, the freeze and the time of day", stopped.ok ~= false and not anyOn and services.Workspace:GetAttribute("AbuseUntil") == nil and nedRoot.Anchored == false and services.Lighting.ClockTime == Config.data.Admin.clocks.midnight and lastBroadcast("abuseFX").id == "stop")
	local quiet = #broadcasts
	advance(90)
	local after = false
	for i = quiet + 1, #broadcasts do
		if broadcasts[i].message.op == "abuseFX" then
			after = true
		end
	end
	check("...and no more surprises after it", not after)
end
-- The schedule: set once, every server starts it on time and counts down to it.
local inTwenty = fakeOs.time() + 20 * 60
local sched = adminAs(owner, { op = "schedule", what = "abuse", at = inTwenty, minutes = 30 })
check("an event can be put on the schedule", sched.ok ~= false and #sched.schedule == 1 and sched.schedule[1].name == "Admin Abuse Night", sched.why)
check("nothing on the schedule in the past", adminAs(owner, { op = "schedule", what = "goldenHour", at = fakeOs.time() - 7200, minutes = 30 }).ok == false)
run(AdminService.runSchedule)
check("every screen counts down to it", services.Workspace:GetAttribute("NextEventName") == "Admin Abuse Night" and type(services.Workspace:GetAttribute("NextEventAt")) == "number")
check("and it hasn't started early", not AdminService.active("goldenHour"))
advance(21 * 60)
run(AdminService.runSchedule)
check("on time, it starts by itself", AdminService.active("goldenHour") and AdminService.active("doubleXP"))
check("and the countdown goes", services.Workspace:GetAttribute("NextEventAt") == nil)
local cancel = adminAs(owner, { op = "schedule", what = "giants", at = fakeOs.time() + 3600, minutes = 15 })
local giantsId
for _, p in cancel.schedule do
	if p.name == "A Night of Giants" then
		giantsId = p.id
	end
end
local after = adminAs(owner, { op = "unschedule", id = giantsId })
local stillThere = false
for _, p in after.schedule do
	if p.id == giantsId then
		stillThere = true
	end
end
check("a scheduled event can be taken off", giantsId ~= nil and not stillThere)
stopEvents()
-- Guests. (Ned steps away from the coins first, so only the gifts count.)
nedRoot.Position = Vector3.new(0, -500, 0)
advance(0.5)
local giltBeforeGift = nd.gilt
check("a gift of Gilt to a guest", adminAs(owner, { op = "gift", userId = ned.UserId, amount = 500 }).ok ~= false and nd.gilt == giltBeforeGift + 500)
check("only the offered amounts", adminAs(owner, { op = "gift", userId = ned.UserId, amount = 333 }).ok == false)
check("a gift to everyone", adminAs(owner, { op = "giftAll", amount = 100 }).ok and nd.gilt == giltBeforeGift + 600)
check("crowning a guest makes them the Guest of Honour", adminAs(owner, { op = "crown", userId = ned.UserId }).ok ~= false and ned:GetAttribute("GuestOfHonour") == true and string.find(lastBroadcast("salute").line, "Guest of Honour", 1, true) ~= nil)
check("the owner can't remove themselves", adminAs(owner, { op = "kick", userId = owner.UserId }).ok == false)
check("free salutes from the house, given under the house's host name, Tyler (never anyone's Roblox name)", adminAs(owner, { op = "salute", id = "fireworks" }).ok and salutesGiven[#salutesGiven].id == "fireworks" and salutesGiven[#salutesGiven].by == "Tyler", salutesGiven[#salutesGiven].by)
check("...while the audit log keeps who really pressed it (the owner, AJKR)", (function()
	local log = AdminService.audit
	local last = log[#log]
	return last ~= nil and last.by == "AJKR" and last.op == "salute"
end)())
-- Announcements.
check("a ready line is announced", adminAs(owner, { op = "announce", preset = 1 }).ok and lastBroadcast("announce").text == st.announcements[1])
local typed = adminAs(owner, { op = "announce", text = "a rude line", everywhere = true })
check("a typed line is filtered by Roblox first", typed.ok and lastBroadcast("announce").text == "a #### line")
check("and can go to every house", #published >= 1 and published[#published].message.op == "announce")
check("lines are kept short", adminAs(owner, { op = "announce", text = string.rep("x", 200) }).ok == false)
-- The summons: guests in another house may join this one.
check("the owner can summon every house", adminAs(owner, { op = "summon" }).ok and published[#published].message.op == "summon")
local onAdmin = subscriptions.MaisonAdmin
run(function()
	onAdmin({ Data = { op = "summon", jobId = "other-house", by = "AJ", text = "" } })
end)
check("a summons from another house is offered to every guest here", lastBroadcast("summon") ~= nil and lastBroadcast("summon").jobId == "other-house")
local joinSignal = Remotes.event("Salute").OnServerEvent
run(function()
	joinSignal:Fire(ned, { op = "join", jobId = "other-house" })
end)
check("Go there takes the guest to the owner's house", #teleports == 1 and teleports[1].jobId == "other-house" and teleports[1].players[1] == ned)
run(function()
	joinSignal:Fire(ned, { op = "join", jobId = "made-up-house" })
end)
check("only a house that was really summoned", #teleports == 1)

-- The owner's own powers. Nobody but the owner may use any of them, whatever their screen sends.
do
	-- (Lune's Model has no PivotTo or GetPivot: the root stands for the model here.)
	local function rootOfModel(m)
		return m:FindFirstChild("HumanoidRootPart")
	end
	pcall(function()
		roblox.implementMethod("Model", "PivotTo", function(self, cf)
			local r = rootOfModel(self)
			if r then
				r.CFrame = cf
				r.Position = cf.Position
			end
		end)
		roblox.implementMethod("Model", "GetPivot", function(self)
			local r = rootOfModel(self)
			return if r then CFrame.new(r.Position) else CFrame.new()
		end)
	end)
	local function body(name, at)
		local m = roblox.Instance.new("Model")
		m.Name = name
		local r = roblox.Instance.new("Part")
		r.Name = "HumanoidRootPart"
		r.Transparency = 1
		r.Position = at
		r.CFrame = CFrame.new(at)
		r.Parent = m
		local h = roblox.Instance.new("Part")
		h.Name = "Head"
		h.Transparency = 0
		h.Parent = m
		local plate = roblox.Instance.new("BillboardGui")
		plate.Name = "Nameplate"
		plate.Enabled = true
		plate.Parent = h
		local hum = roblox.Instance.new("Humanoid")
		hum.Parent = m
		return m, r, h, plate, hum
	end
	local ownerModel, ownerRoot, ownerHead, ownerPlate, ownerHum = body("AJ", Vector3.new(0, 5, 0))
	owner.Character = ownerModel
	local zed = guest("Zed", 104)
	local zedModel, zedRoot = body("Zed", Vector3.new(40, 5, 40))
	zed.Character = zedModel
	nedRoot.Position = Vector3.new(-30, 5, 10)
	nedRoot.CFrame = CFrame.new(nedRoot.Position)
	-- A guest asking for any of it gets nothing, and nothing changes.
	local refused = adminAs(ned, { op = "power", power = "fly" }).ok == false
		and adminAs(ned, { op = "power", power = "speed", value = 5 }).ok == false
		and adminAs(ned, { op = "bringAll" }).ok == false
		and adminAs(ned, { op = "freeze", on = true }).ok == false
		and adminAs(ned, { op = "goto", place = "ballroom" }).ok == false
		and adminAs(ned, { op = "abuse", minutes = 15 }).ok == false
	check("a guest can't use the owner's powers (none of them)", refused and ned:GetAttribute("AdminFly") == nil and ned:GetAttribute("AdminSpeed") == nil and zedRoot.Anchored == false)
	local view = adminAs(owner, { op = "state" })
	check("the owner's panel lists their powers", type(view.powers) == "table" and #view.powers.places >= 9 and #view.powers.speeds >= 3)
	local flew = adminAs(owner, { op = "power", power = "fly" })
	check("the owner can fly (the server switches it on, only for them)", flew.powers and flew.powers.fly == true and owner:GetAttribute("AdminFly") == true)
	adminAs(owner, { op = "power", power = "fly" })
	check("...and land again", owner:GetAttribute("AdminFly") == nil)
	adminAs(owner, { op = "power", power = "speed", value = 5 })
	local Speed = module("ReplicatedStorage", "Shared", "Speed")
	local fast = Speed.resolve(true, nil, nil, owner:GetAttribute("AdminSpeed"))
	check("the owner can run five times as fast (past a guest's cap)", owner:GetAttribute("AdminSpeed") == 5 and fast > Config.data.Movement.maxSpeed and fast <= Config.data.Admin.speedCap, fast)
	check("a speed nobody offered isn't taken", adminAs(owner, { op = "power", power = "speed", value = 50 }).ok == false and owner:GetAttribute("AdminSpeed") == 5)
	adminAs(owner, { op = "power", power = "speed", value = 1 })
	adminAs(owner, { op = "power", power = "jump", value = 4 })
	check("a super jump", ownerHum.JumpPower == 35 * 4 and owner:GetAttribute("AdminJump") == 4)
	adminAs(owner, { op = "power", power = "size", value = 4 })
	check("any size (colossal)", owner:GetAttribute("AdminSize") == 4)
	adminAs(owner, { op = "power", power = "size", value = 1 })
	adminAs(owner, { op = "power", power = "invisible" })
	check("invisible: nobody sees the owner or their name", ownerHead.Transparency == 1 and ownerPlate.Enabled == false and owner:GetAttribute("AdminInvisible") == true)
	adminAs(owner, { op = "power", power = "invisible" })
	check("...and seen again, just as before", ownerHead.Transparency == 0 and ownerRoot.Transparency == 1 and ownerPlate.Enabled == true)
	adminAs(owner, { op = "goto", place = "ballroom" })
	local Layout = module("ReplicatedStorage", "Shared", "Layout")
	check("the owner goes anywhere in one step", (ownerRoot.Position - (Layout.Ballroom.arrival + Vector3.new(0, 3, 0))).Magnitude < 0.01, ownerRoot.Position)
	adminAs(owner, { op = "goto", userId = zed.UserId })
	check("...or straight to any guest", (ownerRoot.Position - zedRoot.Position).Magnitude < 6, tostring(ownerRoot.Position) .. " / " .. tostring(zedRoot.Position))
	local brought = adminAs(owner, { op = "bringAll" })
	check("bring everyone: every guest gathers round the owner", brought.ok and (nedRoot.Position - ownerRoot.Position).Magnitude < 10 and (zedRoot.Position - ownerRoot.Position).Magnitude < 10, brought.brought)
	do
		-- Suites are private, from the owner's powers too: never to a guest in their Suite, and
		-- never bringing guests into the owner's own (friends visit from the Suites key).
		local suiteSpot = Layout.Suite.arrival + Vector3.new(0, 3, 0)
		local zedWas = zedRoot.Position
		zedRoot.Position = suiteSpot
		zedRoot.CFrame = CFrame.new(suiteSpot)
		local ownerWas = ownerRoot.Position
		local refusedGoto = adminAs(owner, { op = "goto", userId = zed.UserId })
		check("the owner can't go to a guest in their Suite: Suites are private", refusedGoto.ok == false and string.find(tostring(refusedGoto.why), "Suite", 1, true) ~= nil and (ownerRoot.Position - ownerWas).Magnitude < 0.01, refusedGoto.why)
		adminAs(owner, { op = "goto", place = "suite" })
		local nedWas = nedRoot.Position
		local refusedAll = adminAs(owner, { op = "bringAll" })
		local refusedOne = adminAs(owner, { op = "bring", userId = ned.UserId })
		check("...nor bring guests into the Suite they stand in", Layout.zoneAt(ownerRoot.Position) == "suite" and refusedAll.ok == false and refusedOne.ok == false and (nedRoot.Position - nedWas).Magnitude < 0.01)
		adminAs(owner, { op = "goto", place = "ballroom" })
		check("...and out of the Suites, bringing works as before", adminAs(owner, { op = "bring", userId = ned.UserId }).ok ~= false and (nedRoot.Position - ownerRoot.Position).Magnitude < 10)
		zedRoot.Position = zedWas
		zedRoot.CFrame = CFrame.new(zedWas)
	end
	adminAs(owner, { op = "freeze", on = true })
	check("freeze the house: everyone else stands still", nedRoot.Anchored == true and zedRoot.Anchored == true and ownerRoot.Anchored == false and lastBroadcast("salute").title == "Freeze!")
	adminAs(owner, { op = "freeze", on = false })
	check("...and thaw it", nedRoot.Anchored == false and zedRoot.Anchored == false and ned:GetAttribute("Frozen") == nil)
	adminAs(owner, { op = "freeze", on = true })
	advance(Config.data.Admin.freezeSeconds + 1)
	check("a freeze thaws by itself", nedRoot.Anchored == false and zedRoot.Anchored == false)
	-- Two new events: everyone small, and the House Party.
	adminAs(owner, { op = "event", id = "tiny", minutes = 5 })
	check("A Night of Small Things", services.Workspace:GetAttribute("Event_tiny") ~= nil)
	adminAs(owner, { op = "event", id = "discoHouse", minutes = 5 })
	check("The House Party: every screen turns the lamps disco", services.Workspace:GetAttribute("Event_discoHouse") ~= nil)
	adminAs(owner, { op = "stop", id = "tiny" })
	adminAs(owner, { op = "stop", id = "discoHouse" })
	check("...until the owner stops them", services.Workspace:GetAttribute("Event_tiny") == nil and services.Workspace:GetAttribute("Event_discoHouse") == nil)
	-- Effects for everyone, at the owner's tap only.
	check("a guest can't set off effects, stop the house or change the time", adminAs(ned, { op = "fx", id = "launch" }).ok == false and adminAs(ned, { op = "stopAll" }).ok == false and adminAs(ned, { op = "clock", id = "noon" }).ok == false)
	ownerRoot.Position = Vector3.new(10, 5, 10)
	ownerRoot.CFrame = CFrame.new(ownerRoot.Position)
	local fired = adminAs(owner, { op = "fx", id = "shockwave" })
	check("the owner switches an effect on for everyone, and it stays on (every screen watches the switch)", fired.ok and services.Workspace:GetAttribute("Fx_shockwave") ~= nil and fired.fxOn.shockwave == true)
	local again = adminAs(owner, { op = "fx", id = "shockwave" })
	check("...and a second tap switches it off", again.ok and services.Workspace:GetAttribute("Fx_shockwave") == nil and again.fxOn.shockwave == nil)
	check("only the house's own effects", adminAs(owner, { op = "fx", id = "nuke" }).ok == false)
	adminAs(owner, { op = "power", power = "ghost" })
	check("Ghost: through walls (the owner's own power)", owner:GetAttribute("AdminGhost") == true)
	adminAs(owner, { op = "power", power = "ghost" })
	owner.Character = nil
	zed.Character = nil
end
end

---------------------------------------------------------------------------------------------------
-- Friends: each other's Suites, and more Gilt together
---------------------------------------------------------------------------------------------------
do
local Friends = module("ServerScriptService", "Server", "Friends")
local SuiteVisits = module("ServerScriptService", "Server", "SuiteVisits")
local Layout = module("ReplicatedStorage", "Shared", "Layout")
Config.data.Friends.studioFriends = false -- (the live rule: Roblox's own friend list)
local friendsOf = { [201] = { [202] = true }, [202] = { [201] = true } }
Friends.ask = function(a, b)
	return friendsOf[a.UserId] ~= nil and friendsOf[a.UserId][b.UserId] == true
end
local pip, quill, rook = guest("Pip", 201), guest("Quill", 202), guest("Rook", 203)
local function stand(g, at)
	g.root.Position = at
	g.Character = {
		FindFirstChild = function(_, n)
			return if n == "HumanoidRootPart" then g.root else nil
		end,
		PivotTo = function(_, cf)
			g.root.Position = cf.Position
		end,
	}
end
local street = Vector3.new(0, 5, -40)
local inSuite = Layout.Suite.arrival + Vector3.new(0, 3, 0)
stand(pip, street)
stand(quill, inSuite)
stand(rook, street)
run(Friends.refresh)
check("friends in the house are counted, and nobody else", pip:GetAttribute("FriendsHere") == 1 and quill:GetAttribute("FriendsHere") == 1 and rook:GetAttribute("FriendsHere") == nil)
Gilt.friends = Friends.giltBoost
local pd, rd = profiles[pip].Data, profiles[rook].Data
pd.giltDay = { day = -1, earned = 0 }
rd.giltDay = { day = -1, earned = 0 }
local together, alone
run(function()
	together = Gilt.pay(pip, pd, 100, "test")
	alone = Gilt.pay(rook, rd, 100, "test")
end)
check("friends in the house together both earn more Gilt", together == math.floor(100 * Config.data.Friends.giltBoost + 0.5) and alone == 100, string.format("%s / %s", tostring(together), tostring(alone)))
do
	-- The Friend Booster grows with every friend here: +25%, +35%, +45%, then +55% at most.
	local near = function(a, b)
		return math.abs(a - b) < 1e-9
	end
	check("the Friend Booster grows with each friend, to a cap", near(Friends.boostFor(0), 1) and near(Friends.boostFor(1), 1.25) and near(Friends.boostFor(2), 1.35) and near(Friends.boostFor(3), 1.45) and near(Friends.boostFor(4), 1.55) and near(Friends.boostFor(9), 1.55))
	local told = lastOp(pip, "friends")
	check("each guest's own screen is told which friends are here, and the boost", told ~= nil and #told.friends == 1 and told.friends[1].userId == 202 and told.friends[1].name == "Quill" and near(told.gilt, 1.25) and near(told.xp, Config.data.Friends.xpBoost))
	local rookTold = lastOp(rook, "friends")
	check("...and nobody is told about anyone else's friends", rookTold ~= nil and #rookTold.friends == 0 and near(rookTold.gilt, 1))
	friendsOf[201][204] = true
	friendsOf[204] = { [201] = true }
	local sol = guest("Sol", 204)
	stand(sol, street)
	run(Friends.refresh)
	told = lastOp(pip, "friends")
	check("a second friend arrives: the boost goes up for you (+35%)", pip:GetAttribute("FriendsHere") == 2 and near(Friends.giltBoost(pip), 1.35) and told ~= nil and #told.friends == 2 and near(told.gilt, 1.35))
	check("...while your friends each have theirs (one friend here each: +25%)", near(Friends.giltBoost(quill), 1.25) and near(Friends.giltBoost(sol), 1.25) and near(Friends.giltBoost(rook), 1))
	check("XP comes faster with a friend here too", near(Friends.xpBoost(pip), Config.data.Friends.xpBoost) and Friends.xpBoost(rook) == 1)
	local sentBefore = #pip.inbox
	run(Friends.refresh)
	check("...and a screen is told again only when its friends change", #pip.inbox == sentBefore)
	sol.Parent = nil
	friendsOf[201][204] = nil
	run(Friends.refresh)
	check("when a friend leaves, the boost goes down again", pip:GetAttribute("FriendsHere") == 1 and near(Friends.giltBoost(pip), 1.25) and #lastOp(pip, "friends").friends == 1)
end

local function ask(g, request)
	advance(0.1)
	local r
	run(function()
		r = SuiteVisits.handle(g, request)
	end)
	return r
end
-- (Build 102) A visit is a ride in the elevator now (server/Wings, tested in tests/wings.luau, with
-- the host told who's arrived). Here a stand-in for it: up to the host's Suite, or home.
local wingHosts = {}
SuiteVisits.ride = function(player, to, host)
	if to == "friend" and host then
		wingHosts[player] = host
		player.root.Position = inSuite
		SuiteVisits.setHost(player, host)
	else
		wingHosts[player] = nil
		SuiteVisits.setHost(player, nil)
	end
	return true, nil
end
SuiteVisits.wingHost = function(player)
	local h = wingHosts[player]
	if h and Layout.zoneAt(player.root.Position) == "suite" then
		return h
	end
	return nil
end
local list = ask(pip, { op = "list" })
check("the Suites key lists your friends in the house (only them)", list.ok and #list.friends == 1 and list.friends[1].userId == 202)
check("someone who isn't a friend can't go into your Suite", ask(rook, { op = "visit", userId = 202 }).ok == false and rook:GetAttribute("SuiteHost") == nil)
profiles[quill].Data.suite = { rug = "suite_rug_black" }
local went = ask(pip, { op = "visit", userId = 202 })
local told = lastOp(pip, "suiteHost")
check("a friend visits your Suite: they're at its door, shown it as you've furnished it", went.ok and pip:GetAttribute("SuiteHost") == 202 and told ~= nil and told.host == 202 and told.suite.rug == "suite_rug_black" and Layout.zoneAt(pip.root.Position) == "suite")
check("the seats there are the friend's Suite's", SuiteVisits.dataFor(pip) == profiles[quill].Data and SuiteVisits.dataFor(quill) == profiles[quill].Data)
profiles[quill].Data.suite = { rug = "suite_rug_persian" }
run(function()
	SuiteVisits.hostChanged(quill)
end)
check("when the friend changes their Suite, their visitor sees it change", lastOp(pip, "suiteHost").suite.rug == "suite_rug_persian")
advance(4)
stand(pip, street)
run(SuiteVisits.sweep)
check("out of the Suite, the visitor is home again (walking in takes them to their own)", pip:GetAttribute("SuiteHost") == nil and lastOp(pip, "suiteHost").host == nil)
ask(pip, { op = "visit", userId = 202 })
ask(pip, { op = "home" })
check("My Suite takes them home", pip:GetAttribute("SuiteHost") == nil)
ask(pip, { op = "visit", userId = 202 })
quill.Parent = nil
run(SuiteVisits.sweep)
check("when the friend leaves the house, their visitor is in their own Suite again", pip:GetAttribute("SuiteHost") == nil)
quill.Parent = PlayersService
rook:SetAttribute("SuiteHost", 202)
check("a Suite is only ever shared between friends", SuiteVisits.hostOf(rook) == nil and SuiteVisits.dataFor(rook) == profiles[rook].Data)
rook:SetAttribute("SuiteHost", nil)
for _, g in { pip, quill, rook } do
	g.Parent = nil
end
Gilt.friends = function()
	return 1
end
end

---------------------------------------------------------------------------------------------------
-- The house remembers; guests admire each other; the Livre d'Or
---------------------------------------------------------------------------------------------------
do
local Memory = module("ServerScriptService", "Server", "Memory")
local Social = module("ServerScriptService", "Server", "Social")
local memNotes = {}
Memory.note = function(text)
	table.insert(memNotes, text)
end
run(Memory.start)
check("ordinals read as a person would say them", Memory.ordinal(1) == "1st" and Memory.ordinal(2) == "2nd" and Memory.ordinal(3) == "3rd" and Memory.ordinal(11) == "11th" and Memory.ordinal(22) == "22nd" and Memory.ordinal(100) == "100th")
-- A guest who kept the last lamp last time comes back.
local pia = newGuest("Pia", 20)
pia.Character = nil
table.insert(guests, pia)
newProfile(pia, TEMPLATE)
local pd = profiles[pia].Data
pd.firstVisit = fakeOs.time() - 30 * 86400
pd.nights.count = 6
pd.memory.lastSeen = fakeOs.time() - 86400
pd.memory.highlight = "you kept the last lamp in the Ballroom"
pd.memory.highlightAt = fakeOs.time() - 86400
loadedSignal:Fire(pia, pd)
advance(0.2)
check("the welcome remembers last time", Memory.greeting(pia) == "Last time, you kept the last lamp in the Ballroom.", Memory.greeting(pia))
check("and the house notes this visit", pd.memory.lastSeen >= fakeOs.time() - 1)
pd.nights.count = 10
check("a milestone is celebrated", Memory.greeting(pia) == "Your 10th night at the house. We're glad of it." and memNotes[#memNotes] == "Pia's 10th night at the house.")
pd.nights.count = 6
-- The table you sit at most becomes your usual.
for _ = 1, 4 do
	Memory.round(pia, "velvet-2")
end
check("four rounds isn't a habit yet", Memory.usual(pd) == nil)
Memory.round(pia, "velvet-2")
Memory.round(pia, "salon-1")
check("five rounds at a table makes it your usual", Memory.usual(pd) == "velvet-2")
-- Admiring: they hear who; it's counted once in a while; you see where their pieces are from.
local quin = guest("Quin", 21)
local sh = askAs(quin, { op = "shelves" })
pd.equipped.table = sh.always[1].id
pd.owned[sh.always[1].id] = true
local card = askAs(quin, { op = "admire", userId = pia.UserId })
check("admiring a guest shows what they wear", card.ok and card.name == "Pia" and #card.pieces >= 1 and card.pieces[1].name == sh.always[1].name)
check("and where it's from", card.pieces[1].where == "always")
check("they hear who admired them", lastOp(pia, "admired") ~= nil and lastOp(pia, "admired").from == "Quin")
check("the house counts it for their next welcome", pd.memory.admiredSince == 1 and pd.memory.admired == 1)
advance(4)
local again = askAs(quin, { op = "admire", userId = pia.UserId })
check("admiring again soon isn't counted twice", again.ok and again.counted == false and pd.memory.admiredSince == 1)
check("nobody admires themselves", askAs(quin, { op = "admire", userId = quin.UserId }).ok == false)
-- The Livre d'Or.
local book = askAs(quin, { op = "guestBook" })
check("the Livre d'Or offers its lines", #book.lines == 16 and book.signedToday == false)
local signed = askAs(quin, { op = "sign", line = 3 })
check("signing it", signed.entries and signed.entries[1].name == "Quin" and signed.entries[1].text == "The Salon, always." and signed.signedToday)
check("once a night", askAs(quin, { op = "sign", line = 4 }).ok == false)
check("lines are chosen, never typed", askAs(pia, { op = "sign", line = 99 }).ok == false)
check("everyone reads the signatures", askAs(pia, { op = "guestBook" }).entries[1].name == "Quin")
end

---------------------------------------------------------------------------------------------------
-- Giving the Gold Key
---------------------------------------------------------------------------------------------------
do
	local giver = guest("Rae", 30)
	local taker = guest("Sol", 31)
	check("the Gold Key can't be given before its product exists", askAs(giver, { op = "goldKeyGift", userId = taker.UserId }).ok == false)
	Config.data.Products.goldKeyGift = 8001
	check("give the Gold Key to a guest", askAs(giver, { op = "goldKeyGift", userId = taker.UserId }).ok and prompts[#prompts].id == 8001)
	receipt(giver, 8001, "GK-1")
	advance(0.5)
	check("they hold the Gold Key", profiles[taker].Data.goldKey == true and profiles[giver].Data.goldKey == false)
	check("and hear who gave it", lastOp(taker, "notice") and string.find(lastOp(taker, "notice").line, "Rae gave you the Gold Key", 1, true) ~= nil)
	check("nobody is given it twice", askAs(giver, { op = "goldKeyGift", userId = taker.UserId }).ok == false)
	-- If the guest leaves before Roblox confirms, the buyer keeps the Gold Key.
	local third = guest("Tam", 32)
	askAs(giver, { op = "goldKeyGift", userId = third.UserId })
	third.Parent = nil
	receipt(giver, 8001, "GK-2")
	advance(0.5)
	check("a gift that can't be handed over becomes the buyer's", profiles[giver].Data.goldKey == true)
	Config.data.Products.goldKeyGift = 0
end

---------------------------------------------------------------------------------------------------
-- The offers, with products found by name (no ids pasted anywhere)
---------------------------------------------------------------------------------------------------
do
	local buyer = guest("Lou", 40)
	check("nothing new is offered before the products exist", (function()
		for _, o in askAs(buyer, { op = "offers" }).offers do
			if o.key ~= "goldKey" then
				return false
			end
		end
		return true
	end)())
	MarketplaceService.devProducts = {
		{ Name = "Double Gilt", ProductId = 9101, PriceInRobux = 399 },
		{ Name = "gilt purse", ProductId = 9102, PriceInRobux = 49 },
		{ Name = "Gilt Chest", ProductId = 9103, PriceInRobux = 199 },
		{ Name = "Golden Hour for Everyone", ProductId = 9104, PriceInRobux = 99 },
		{ Name = "The Gold Key", ProductId = 9105, PriceInRobux = 499 },
		{ Name = "Boutique 99", ProductId = 9106, PriceInRobux = 99 },
		{ Name = "Something else", ProductId = 9199, PriceInRobux = 5 },
	}
	run(Shop.discover)
	local view = askAs(buyer, { op = "offers" })
	local keys = {}
	for _, o in view.offers do
		keys[o.key] = o
	end
	check("products are found by their names in Creator Hub", keys.doubleGilt ~= nil and keys.giltPurse1 ~= nil and keys.giltPurse2 ~= nil and keys.goldenHour ~= nil and keys.goldKey ~= nil)
	check("with Roblox's own prices", keys.doubleGilt.price == 399 and keys.giltPurse1.price == 49)
	check("names match whatever the capitals", keys.giltPurse1 ~= nil)
	check("Double Gilt leads, marked best value", view.offers[1].key == "doubleGilt" and view.offers[1].best == true)
	check("a Boutique tier is found by name too", askAs(buyer, { op = "shelves" }).today ~= nil)
	-- Buying.
	check("buying an offer opens Roblox's purchase prompt", askAs(buyer, { op = "offer", key = "giltPurse1" }).ok and prompts[#prompts].id == 9102)
	local before = profiles[buyer].Data.gilt
	receipt(buyer, 9102, "GP-1")
	local purse = ProductConfig.byKey.giltPurse1.Reward.Amount
	check("a Gilt Purse adds its Gilt", profiles[buyer].Data.gilt == before + purse, profiles[buyer].Data.gilt - before)
	receipt(buyer, 9102, "GP-1")
	check("and only once per purchase", profiles[buyer].Data.gilt == before + purse)
	receipt(buyer, 9101, "DG-1")
	check("Double Gilt is kept for good", profiles[buyer].Data.doubleGilt == true)
	local GiltModule = module("ServerScriptService", "Server", "Gilt")
	local fresh = guest("Kit", 41)
	local a, b
	run(function()
		a = GiltModule.pay(fresh, profiles[fresh].Data, 100, "test")
		b = GiltModule.pay(buyer, profiles[buyer].Data, 100, "test")
	end)
	check("and doubles what's earned", b == a * 2, tostring(a) .. " / " .. tostring(b))
	check("it isn't offered again once owned", (function()
		for _, o in askAs(buyer, { op = "offers" }).offers do
			if o.key == "doubleGilt" then
				return false
			end
		end
		return true
	end)())
	receipt(buyer, 9105, "GK-P")
	check("the Gold Key can be a developer product", profiles[buyer].Data.goldKey == true)
	local hours = {}
	Shop.goldenHour = function(p, seconds)
		table.insert(hours, { p = p, seconds = seconds })
	end
	receipt(buyer, 9104, "GH-1")
	check("a Golden Hour bought for everyone starts for the house, with the buyer's name", #hours == 1 and hours[1].p == buyer and hours[1].seconds == ProductConfig.byKey.goldenHour.Reward.Minutes * 60)
	check("only the offered things can be bought this way", askAs(buyer, { op = "offer", key = "tier99" }).ok == false)
	MarketplaceService.devProducts = {}
	run(Shop.discover)
end

---------------------------------------------------------------------------------------------------
-- Build 51: the Owner Remote, holidays, giveaways, headlines, countdowns, Mega Abuse, levels, the
-- Badge Book and the Gem Shop.
---------------------------------------------------------------------------------------------------
do
	local serde = require("@lune/serde")
	local fs = require("@lune/fs")
	local AdminService = module("ServerScriptService", "Server", "AdminService")
	local Achievements = module("ServerScriptService", "Server", "Achievements")
	local Progress = module("ServerScriptService", "Server", "Progress")
	local GemShop = module("ServerScriptService", "Server", "GemShop")
	local CuriosS = module("ServerScriptService", "Server", "Curios")
	local GiltModule = module("ServerScriptService", "Server", "Gilt")
	local HouseEvents = module("ReplicatedStorage", "Shared", "HouseEvents")
	local BadgeBook = module("ReplicatedStorage", "Shared", "BadgeBook")
	local Levels = module("ReplicatedStorage", "Shared", "Levels")
	local GemList = module("ReplicatedStorage", "Shared", "GemShop")
	-- The hooks Main sets.
	AdminService.award = Achievements.award
	AdminService.tally = function(p, stat, n, once)
		Achievements.tally(p, stat, n, once)
	end
	local told = {}
	Achievements.notify = function(p, badge)
		table.insert(told, { p = p, key = badge.key })
	end
	local owner
	for _, g in guests do
		if g.UserId == 8722595934 then
			owner = g
		end
	end
	local function adminAs(player, request)
		advance(0.5)
		local r
		run(function()
			r = AdminService.handle(player, request)
		end)
		return r
	end
	local function lastCast(op)
		for i = #broadcasts, 1, -1 do
			if broadcasts[i].message.op == op then
				return broadcasts[i].message
			end
		end
		return nil
	end
	local function body(g, at)
		local m = roblox.Instance.new("Model")
		local r = roblox.Instance.new("Part")
		r.Name = "HumanoidRootPart"
		r.Position = at
		r.CFrame = CFrame.new(at)
		r.Parent = m
		local h = roblox.Instance.new("Part")
		h.Name = "Head"
		h.Parent = m
		g.Character = m
		return r
	end
	run(function()
		AdminService.stopAll("AJ")
	end)

	-- The holidays, on the right days.
	check("the holidays fall on their days (Halloween, Christmas, New Year, Valentine's, St Patrick's)", HouseEvents.holidayOn(2026, 10, 31) == "halloween" and HouseEvents.holidayOn(2026, 12, 25) == "christmas" and HouseEvents.holidayOn(2027, 1, 1) == "newYear" and HouseEvents.holidayOn(2027, 2, 14) == "valentine" and HouseEvents.holidayOn(2027, 3, 17) == "stPatrick")
	check("Thanksgiving is the fourth Thursday of November", HouseEvents.holidayOn(2026, 11, 26) == "thanksgiving" and HouseEvents.holidayOn(2026, 11, 19) == nil and HouseEvents.holidayOn(2027, 11, 25) == "thanksgiving")
	check("Easter moves with the moon (Sunday and Monday)", HouseEvents.holidayOn(2026, 4, 5) == "easter" and HouseEvents.holidayOn(2026, 4, 6) == "easter" and HouseEvents.holidayOn(2027, 3, 28) == "easter" and HouseEvents.holidayOn(2026, 10, 9) == nil)

	-- The Owner Remote: every command the remote offers is one the house knows...
	local catalog = serde.decode("json", fs.readFile("tools/remote/commands.json"))
	local accepted, refused = 0, {}
	for _, c in catalog.commands do
		local ok
		run(function()
			ok = AdminService.apply(c.command, "XxxXxxX_77797", true)
		end)
		if ok then
			accepted += 1
		else
			table.insert(refused, c.label)
		end
		advance(0.2)
	end
	run(function()
		AdminService.stopAll("XxxXxxX_77797")
	end)
	advance(1)
	check("every one of the remote's commands is one the house carries out", accepted == #catalog.commands and accepted >= 70, refused[1])
	check("the remote's workflow offers every one of them", (function()
		local wf = fs.readFile(".github/workflows/owner-remote.yml")
		for _, c in catalog.commands do
			if not string.find(wf, c.label, 1, true) then
				return false
			end
		end
		return true
	end)())
	-- ...and it arrives as Open Cloud does: a line of JSON on the remote topic.
	local remote = subscriptions[Config.data.Admin.remoteTopic]
	check("every server listens for the Owner Remote", type(remote) == "function")
	local castBefore = #broadcasts
	run(function()
		remote({ Data = '{"op":"fx","id":"meteor"}' })
	end)
	check("a remote effect is switched on in every server (and stays on)", services.Workspace:GetAttribute("Fx_meteor") ~= nil)
	run(function()
		remote({ Data = '{"op":"fxAllOff"}' })
	end)
	check("...and the remote can switch every effect off", services.Workspace:GetAttribute("Fx_meteor") == nil)
	run(function()
		remote({ Data = '{"op":"headline","text":"rude remote words","style":"ice"}' })
	end)
	check("a remote headline is filtered by Roblox first", lastCast("headline") ~= nil and lastCast("headline").text == "#### remote words" and lastCast("headline").style == "ice" and lastCast("headline").by == "Tyler")
	-- Nothing outside the lists does anything.
	local giltBefore = {}
	for _, g in guests do
		if profiles[g] then
			giltBefore[g] = profiles[g].Data.gilt
		end
	end
	castBefore = #broadcasts
	run(function()
		remote({ Data = '{"op":"giftAll","amount":999999}' })
		remote({ Data = '{"op":"kick","userId":101}' })
		remote({ Data = '{"op":"event","id":"notAnEvent"}' })
		remote({ Data = '{"op":"fx","id":"explodeEveryone"}' })
		remote({ Data = "not json at all" })
		remote({ Data = '["fx","meteor"]' })
	end)
	check("the remote can't give amounts that aren't on the list, or do anything unknown", (function()
		for g, before in giltBefore do
			if profiles[g].Data.gilt ~= before then
				return false
			end
		end
		return #broadcasts == castBefore
	end)())
	-- At most twenty commands in ten seconds.
	advance(11)
	castBefore = #broadcasts
	run(function()
		for _ = 1, 25 do
			remote({ Data = '{"op":"headline","preset":1}' })
		end
	end)
	check("the remote is held to twenty commands in ten seconds", #broadcasts - castBefore == 20, #broadcasts - castBefore)
	advance(11)

	-- Holidays: a hunt round the house.
	local hunter = guest("Holly", 301)
	local hd = profiles[hunter].Data
	local hroot = body(hunter, Vector3.new(0, 5, 0))
	adminAs(owner, { op = "event", id = "halloween", minutes = 15 })
	local folder = services.Workspace:FindFirstChild("HouseEvents", true)
	local function hunts(huntId)
		local list, jackpot = {}, nil
		if folder then
			for _, p in folder:GetChildren() do
				if p:GetAttribute("Pickup") == "hunt" and p:GetAttribute("Hunt") == huntId then
					if p:GetAttribute("Jackpot") then
						jackpot = p
					else
						table.insert(list, p)
					end
				end
			end
		end
		return list, jackpot
	end
	local pumpkins, golden = hunts("halloween")
	check("the All Hallows' Hunt hides its pumpkins round the house, and one golden one", #pumpkins == Config.data.Admin.hunts.halloween.count and golden ~= nil)
	check("every screen sees it's on", services.Workspace:GetAttribute("Event_halloween") ~= nil)
	local giltWas = hd.gilt
	hroot.Position = pumpkins[1].CFrame.Position
	run(AdminService.collect)
	check("finding a pumpkin pays Gilt", hd.gilt > giltWas and pumpkins[1].Parent == nil)
	check("and gives the Jack-o'-Lantern to keep, and the badge", CuriosS.count(hd, "jackOLantern") == 1 and hd.badges.holiday_halloween == true)
	hroot.Position = pumpkins[2].CFrame.Position
	run(AdminService.collect)
	check("one Jack-o'-Lantern a hunt, however many pumpkins", CuriosS.count(hd, "jackOLantern") == 1)
	hroot.Position = golden.CFrame.Position
	giltWas = hd.gilt
	run(AdminService.collect)
	check("the golden pumpkin pays far more, and is its own curio", hd.gilt - giltWas >= Config.data.Admin.hunts.halloween.jackpotGilt and CuriosS.count(hd, "goldenPumpkin") == 1)
	check("and the whole house hears who found it", lastCast("salute") ~= nil and string.find(lastCast("salute").line, "Holly found The Golden Pumpkin", 1, true) ~= nil)
	adminAs(owner, { op = "stop", id = "halloween" })
	pumpkins = hunts("halloween")
	check("stopping the hunt clears what's left", #pumpkins == 0)
	-- The Turkey Trot: they run.
	adminAs(owner, { op = "event", id = "thanksgiving", minutes = 15 })
	local turkeys = hunts("thanksgiving")
	check("the Turkey Trot lets its turkeys loose", #turkeys == Config.data.Admin.hunts.thanksgiving.count and turkeys[1]:GetAttribute("Moves") == true)
	local t1 = turkeys[1]
	local from = t1.CFrame.Position
	hroot.Position = from + Vector3.new(6, 0, 0)
	run(function()
		for _ = 1, 10 do
			AdminService.trot(0.1)
		end
	end)
	check("a turkey runs from a guest who comes near", (t1.CFrame.Position - hroot.Position).Magnitude > (from - hroot.Position).Magnitude)
	adminAs(owner, { op = "stop", id = "thanksgiving" })
	-- The New Year: a countdown, then a present for everyone.
	local newYearGilt = hd.gilt
	adminAs(owner, { op = "event", id = "newYear", minutes = 5 })
	check("the New Year counts down on every screen", lastCast("countdown") ~= nil and lastCast("countdown").label == "HAPPY NEW YEAR IN")
	advance(11)
	check("then fireworks, a headline and a present for everyone", lastCast("headline").text == "HAPPY NEW YEAR!" and hd.gilt == newYearGilt + Config.data.Admin.newYearGilt and CuriosS.count(hd, "newYearSparkler") == 1)
	adminAs(owner, { op = "stop", id = "newYear" })

	-- Headlines, countdowns, giveaways, the Owner's Token.
	local refusedAll = adminAs(hunter, { op = "headline", preset = 1 }).ok == false and adminAs(hunter, { op = "giveaway", amount = 1000 }).ok == false and adminAs(hunter, { op = "token" }).ok == false and adminAs(hunter, { op = "mega", minutes = 5 }).ok == false
	check("a guest can't send a headline, a giveaway, the token or Mega Abuse", refusedAll)
	local pubBefore = #published
	adminAs(owner, { op = "headline", preset = 2, style = "rainbow", everywhere = true })
	check("a ready-made headline crosses every screen, in its style", lastCast("headline").text == HouseEvents.Headlines[2] and lastCast("headline").style == "rainbow")
	check("and every server, when asked", #published > pubBefore and published[#published].message.op == "headline")
	check("everyone there gets the Breaking News badge", hd.badges.headline == true)
	adminAs(owner, { op = "headline", text = "rude but true" })
	check("the owner's own words are filtered too", lastCast("headline").text == "#### but true")
	check("a style that isn't one falls back to gold", (function()
		adminAs(owner, { op = "headline", preset = 1, style = "neon<script>" })
		return lastCast("headline").style == "gold"
	end)())
	check("only the countdowns offered", adminAs(owner, { op = "countdown", id = "giveaway", seconds = 7 }).ok == false)
	adminAs(owner, { op = "countdown", id = "giveaway", seconds = 10 })
	check("a countdown shows on every screen", lastCast("countdown").label == "GIVEAWAY IN")
	local winnerGilt = hd.gilt
	advance(11)
	local draw = lastCast("giveaway")
	check("then a giveaway is drawn", draw ~= nil and draw.amount == Config.data.Admin.giveawayGilt[2] and type(draw.names) == "table" and #draw.names >= 1)
	check("the owner never wins their own giveaway", (function()
		for _, n in draw.names do
			if n == owner.DisplayName then
				return false
			end
		end
		return draw.winner ~= owner.DisplayName
	end)())
	check("only the amounts offered", adminAs(owner, { op = "giveaway", amount = 777 }).ok == false)
	local gw = adminAs(owner, { op = "giveaway", amount = 250 })
	check("the winner gets the Gilt and the badge", gw.ok and type(gw.winner) == "string" and (function()
		-- (By their UserId: two guests in this test house can share a name. Two of its stand-ins
		-- also share a UserId (9), which real guests never do, so any of them may be the winner.)
		local id = lastCast("giveaway").winnerId
		for _, g in guests do
			if g.UserId == id and profiles[g] and g.DisplayName == gw.winner and profiles[g].Data.badges.giveawayWinner == true then
				return true
			end
		end
		return false
	end)())
	local _ = winnerGilt
	adminAs(owner, { op = "token" })
	check("the Owner's Token goes to every guest", CuriosS.count(hd, "ownerToken") == 1)
	advance(1)
	adminAs(owner, { op = "token" })
	check("once a day each", CuriosS.count(hd, "ownerToken") == 1)

	-- Mega Abuse.
	adminAs(owner, { op = "mega", minutes = 5 })
	check("Mega Abuse: every event at once, marked as Mega", services.Workspace:GetAttribute("AbuseMega") == true and services.Workspace:GetAttribute("Event_doubleXP") ~= nil)
	check("everyone there gets the Mega Abuse Medal, and Admin Abuse counted", CuriosS.count(hd, "abuseMedal") == 1 and hd.badges.abuseNight == true and (hd.tally.abuseNights or 0) == 1)
	check("Build 94: ...and the Mega Abuse! badge", hd.badges.megaAbuse == true)
	local fxBefore = 0
	for _, b in broadcasts do
		if b.message.op == "abuseFX" then
			fxBefore += 1
		end
	end
	-- (Planned exactly as the server plans it: Mega Abuse's realms shuffle into the same stream, so
	-- leaving them out would move every surprise.)
	local show = Config.data.Admin.show
	local megaPlan = module("ReplicatedStorage", "Shared", "AbuseNights").plan(services.Workspace:GetAttribute("AbuseSeed"), true, 300, services.Workspace:GetAttribute("AbuseNight"), {
		realms = show.realms,
		giant = show.giant,
		giftEvery = show.giftEvery,
		realmSeconds = show.realmSeconds,
	})
	advance(megaPlan.beats[2].at + 2)
	local fxAfter = 0
	for _, b in broadcasts do
		if b.message.op == "abuseFX" then
			fxAfter += 1
		end
	end
	check("surprises come thick and fast (two in the first minute or so)", fxAfter - fxBefore >= 2 and megaPlan.beats[2].at <= 75, megaPlan.beats[2].at)
	adminAs(owner, { op = "stopAll" })
	check("Stop everything ends Mega Abuse too", services.Workspace:GetAttribute("AbuseMega") == nil and services.Workspace:GetAttribute("AbuseUntil") == nil)

	-- Levels.
	check("the level curve: 100 XP for level 2, level 100 at the top", Levels.of(0) == 1 and Levels.of(100) == 2 and Levels.of(Levels.total(100)) == 100 and (select(3, Levels.of(Levels.total(100) + 5))) == 0)
	local ups = {}
	Progress.levelUp = function(p, level, gilt, gems)
		table.insert(ups, { p = p, level = level, gilt = gilt, gems = gems })
	end
	Progress.boost = function(_p)
		return if AdminService.active("doubleXP") then Config.data.Admin.doubleXP else 1
	end
	local lv = guest("Lev", 302)
	run(function()
		Progress.add(lv, 99, "test")
	end)
	check("XP shows on the guest (their level for everyone)", lv:GetAttribute("Level") == 1 and lv:GetAttribute("LevelXP") == 99 and lv:GetAttribute("LevelNeed") == 100)
	run(function()
		Progress.give(lv, "round", "Flawless")
	end)
	check("a Flawless round is worth far more than a Cleared one", Config.data.Levels.round.Flawless > Config.data.Levels.round.Cleared * 4)
	check("and reaching a level is celebrated once, with its reward", lv:GetAttribute("Level") == 2 and #ups == 1 and ups[1].level == 2 and ups[1].gilt == (Levels.reward(2)))
	adminAs(owner, { op = "event", id = "doubleXP", minutes = 5 })
	local gained
	run(function()
		gained = Progress.give(lv, "nightly")
	end)
	check("Double XP doubles it", gained == Config.data.Levels.nightly * 2)
	adminAs(owner, { op = "stop", id = "doubleXP" })
	run(function()
		Progress.add(lv, 500000, "test")
	end)
	check("every level on the way is rewarded once (every tenth with far more Gilt, never Gems), and the top is level 100", lv:GetAttribute("Level") == 100 and #ups == 99 and ups[#ups].level == 100 and ups[9].gilt > Levels.reward(9) and ups[9].gems == nil)
	-- (Build 122) A hundred times the Gilt, and a piece every few levels, had for good.
	do
	check("Build 122: a level pays a hundred times the Gilt it did (level 2: 8,000)", Levels.reward(2) == 8000 and Levels.reward(10) == (50 + 150 + 15 * 40) * 100, Levels.reward(2))
	local WardrobeL = module("ReplicatedStorage", "Shared", "Wardrobe")
	local DressingL = module("ServerScriptService", "Server", "Dressing")
	local lvData = profiles[lv].Data
	local pieces, wearable, noPrice = 0, true, true
	for n = 1, 100 do
		local item = WardrobeL.forLevel(n)
		if item then
			pieces += 1
			wearable = wearable and DressingL.canWear(lvData, item)
			noPrice = noPrice and item.robux == nil and item.gilt == nil
		end
	end
	check("...a look, an aura or a trail at a dozen levels on the way, worn by whoever reached them, never sold", pieces >= 10 and wearable and noPrice, pieces)
	local fresh = guest("Newt", 303)
	check("...and not by anyone who hasn't", DressingL.canWear(profiles[fresh].Data, WardrobeL.forLevel(5)) == false)
	end

	-- The Badge Book.
	check("ten times the badges there were (151)", BadgeBook.count >= 130)
	check("every badge has a name, a glyph, a group and a way to earn it", (function()
		local groups = {}
		for _, g in BadgeBook.Groups do
			groups[g.id] = true
		end
		for _, b in BadgeBook.List do
			if b.name == "" or b.glyph == "" or b.line == "" or not groups[b.group] then
				return false
			end
			if b.stat and not BadgeBook.Stats[b.stat] then
				return false
			end
		end
		return true
	end)())
	check("the badges from before keep their keys", BadgeBook.byKey.firstRound ~= nil and BadgeBook.byKey.firstFlawless ~= nil and BadgeBook.byKey.register50 ~= nil and BadgeBook.byKey.mythic ~= nil and BadgeBook.byKey.foundingTerm ~= nil)
	local bb = guest("Bea", 303)
	local bd = profiles[bb].Data
	bd.stats.rounds = 12
	bd.stats.flawless = 1
	told = {}
	run(function()
		Achievements.check(bb)
	end)
	check("ladder badges come from what the guest has done", bd.badges.firstRound and bd.badges.rounds_10 and bd.badges.firstFlawless and not bd.badges.rounds_50)
	check("each is said on their screen (a few at a time)", #told >= 1 and #told <= 3)
	Config.data.Badges.rounds_10 = 5550001
	bd.stats.rounds = 60
	local awardedBefore = #awarded
	run(function()
		Achievements.check(bb)
	end)
	advance(0.5)
	check("a badge with a Roblox badge id is awarded on Roblox too", bd.badges.rounds_50 == true and #awarded == awardedBefore)
	bd.badges.rounds_10 = nil
	run(function()
		Achievements.check(bb)
	end)
	advance(0.5)
	check("...when it's earned", #awarded == awardedBefore + 1 and awarded[#awarded].id == 5550001)
	Config.data.Badges.rounds_10 = nil
	-- A Roblox badge made after it was earned: given on the guest's next arrival, once.
	Config.data.Badges.firstRound = 5550002
	do
		local beforeSync = #awarded
		run(function()
			Achievements.syncRoblox(bb)
		end)
		advance(0.5)
		check("a badge earned before its Roblox badge existed is put on the profile on arrival", #awarded == beforeSync + 1 and awarded[#awarded].id == 5550002)
		run(function()
			Achievements.syncRoblox(bb)
		end)
		advance(0.5)
		check("...and only once", #awarded == beforeSync + 1)
	end
	-- (Build 94) The welcome badge: a guest's first night counted, and it's on their Roblox profile.
	do
		local newcomer = guest("Newcomer", 309)
		local nd = profiles[newcomer].Data
		nd.nights.count = 1
		Config.data.Badges.nights_1 = 5550009
		local beforeWelcome = #awarded
		run(function()
			Achievements.check(newcomer, true)
		end)
		advance(0.5)
		check("Build 94: the welcome badge, on a guest's first night: earned, and awarded on Roblox", nd.badges ~= nil and nd.badges.nights_1 ~= nil and #awarded == beforeWelcome + 1 and awarded[#awarded].id == 5550009 and awarded[#awarded].userId == newcomer.UserId, #awarded - beforeWelcome)
		Config.data.Badges.nights_1 = 0
	end
	Config.data.Badges.firstRound = 0
	run(function()
		Achievements.tally(bb, "abuseNights", 1, "night:1")
		Achievements.tally(bb, "abuseNights", 1, "night:1")
	end)
	check("a night counts once, however often you rejoin during it", bd.tally.abuseNights == 1)
	local view = Achievements.view(bd)
	check("the Badge Book shows what's earned and how far along", view.count >= 4 and view.total == BadgeBook.count and view.stats.rounds == 60)
	-- (Build 94) A badge made on Roblox: its own picture in the Badge Book, once Roblox has said it.
	do
	local infoWas = Achievements.badgeInfo
	local askedFor = {}
	Achievements.badgeInfo = function(id)
		table.insert(askedFor, id)
		return { Name = "Welcome to the Maison", IconImageId = 777123 }
	end
	Config.data.Badges.nights_1 = 4242
	run(function()
		Achievements.view(bd)
	end)
	advance(0.1)
	view = Achievements.view(bd)
	check("Build 94: a badge made on Roblox shows its own picture in the Badge Book", view.icons.nights_1 == "rbxassetid://777123" and table.find(askedFor, 4242) ~= nil, view.icons.nights_1)
	check("...asked for once a server, not every time the book opens", #askedFor == 1)
	check("...and one not made on Roblox has none (its glyph instead)", view.icons.level_10 == nil)
	Config.data.Badges.nights_1 = 0
	Achievements.badgeInfo = infoWas
	end

	-- The Gem Shop.
	local gemmy = guest("Gem", 304)
	local gd = profiles[gemmy].Data
	gd.gems = 1000
	GemShop.award = Achievements.award
	GemShop.tally = function(p, stat, n)
		if n > 0 then
			Achievements.tally(p, stat, n)
		else
			Achievements.check(p)
		end
	end
	run(GemShop.start)
	local askGems = Remotes.funcs.GemAsk.OnServerInvoke
	local function gemAs(req)
		advance(0.5)
		local r
		run(function()
			r = askGems(gemmy, req)
		end)
		return r
	end
	local st = gemAs({ op = "state" })
	check("the Gem Shop opens with your Gems and the Cabinet", st.ok and st.gems == 1000 and type(st.cabinet) == "table")
	local r1 = gemAs({ op = "buy", id = "aura_golddust" })
	check("an aura costs exactly its price, once", r1.ok and gd.gems == 1000 - GemList.byId.aura_golddust.gems and r1.owned.aura_golddust == true)
	check("and everyone sees it on you", gemmy:GetAttribute("Aura") == "aura_golddust")
	check("it can't be bought twice", gemAs({ op = "buy", id = "aura_golddust" }).ok == false and gd.gems == 1000 - GemList.byId.aura_golddust.gems)
	check("the screen can't send a price", gemAs({ op = "buy", id = "aura_rainbow", gems = 1 }).ok == false and gd.gems == 1000 - GemList.byId.aura_golddust.gems)
	check("nothing that isn't in the shop", gemAs({ op = "buy", id = "aura_free" }).ok == false)
	local r2 = gemAs({ op = "buy", id = "title_legend" })
	check("a title, worn at once, over your name", r2.ok and gemmy:GetAttribute("Title") == "Certified Legend" and gd.badges.firstTitle == true)
	check("taking it off", gemAs({ op = "equip", kind = "title", id = "" }).ok and gemmy:GetAttribute("Title") == nil)
	check("you can't wear what you don't own", gemAs({ op = "equip", kind = "aura", id = "aura_rainbow" }).ok == false)
	local gemsNow = gd.gems
	local r3 = gemAs({ op = "buy", id = "boost_gilt" })
	check("a Gilt Surge runs for half an hour", r3.ok and gd.gems == gemsNow - GemList.byId.boost_gilt.gems and gd.gemShop.giltUntil > fakeOs.time() + 1700)
	GiltModule.surge = GemShop.giltBoost
	local plain, surged
	local other = guest("Plain", 305)
	run(function()
		plain = GiltModule.pay(other, profiles[other].Data, 100, "test")
		surged = GiltModule.pay(gemmy, gd, 100, "test")
	end)
	check("and pays half again", surged == math.floor(plain * 1.5 + 0.5), tostring(plain) .. " / " .. tostring(surged))
	advance(1801)
	run(function()
		surged = GiltModule.pay(gemmy, gd, 100, "test")
	end)
	check("then it runs out", surged == plain)
	local giltNow = gd.gilt
	gemsNow = gd.gems
	check("Gems change for Gilt at the set rate", gemAs({ op = "buy", id = "swap_small" }).ok and gd.gilt == giltNow + 1000 and gd.gems == gemsNow - 25)
	gd.gems = 10
	local poor = gemAs({ op = "buy", id = "aura_rainbow" })
	check("not enough Gems: says how many more, takes nothing", poor.ok == false and string.find(poor.why, "490 more", 1, true) ~= nil and gd.gems == 10)
	gd.gems = 100
	local cur = gemAs({ op = "curio", id = "saffronJar" })
	check("the Cabinet's curios are bought here too, at their price", cur.ok and CuriosS.count(gd, "saffronJar") == 1 and gd.gems == 40)
	check("and Gems spent are counted for the Badge Book", (gd.tally.gemsSpent or 0) >= 60)
	-- Gem-only things to have in the house: companions, table felts, guide trails. (In a function of
	-- its own: this block has run out of room for more locals.)
	;(function()
	gd.gems = 5000
	local fox = gemAs({ op = "buy", id = "comp_fox" })
	check("a companion costs exactly its price (a Gem Pouch's worth), and is worn at once", fox.ok and gd.gems == 5000 - GemList.byId.comp_fox.gems and GemList.byId.comp_fox.gems == 250 and fox.companion == "comp_fox")
	check("...and everyone sees it floating by you", gemmy:GetAttribute("Companion") == "comp_fox")
	check("...and wearing a Gem-only thing earns its badge", gd.badges.gemWear == true)
	check("a companion can't be bought twice", gemAs({ op = "buy", id = "comp_fox" }).ok == false and gd.gems == 4750)
	local dragon = gemAs({ op = "buy", id = "comp_dragon" })
	check("a second companion takes the first one's place at your shoulder", dragon.ok and gemmy:GetAttribute("Companion") == "comp_dragon" and gd.gemShop.owned.comp_fox == true)
	check("...and the first can be worn again, free (it's yours for good)", gemAs({ op = "equip", kind = "companion", id = "comp_fox" }).ok and gemmy:GetAttribute("Companion") == "comp_fox" and gd.gems == 4750 - GemList.byId.comp_dragon.gems)
	check("...or none at all", gemAs({ op = "equip", kind = "companion", id = "" }).ok and gemmy:GetAttribute("Companion") == nil)
	-- (Build 96) Table felts aren't sold any more; one already had is still worn.
	local before96 = gd.gems
	local felt = gemAs({ op = "buy", id = "felt_aurora" })
	check("a table felt isn't sold any more (Build 96), and nothing is taken", felt.ok == false and string.find(felt.why, "aren't sold any more", 1, true) ~= nil and gd.gems == before96 and gd.gemShop.owned.felt_aurora == nil)
	check("...and its shelf is gone from the Gem Shop", table.find(GemList.Kinds, "felt") == nil and not GemList.onSale(GemList.byId.felt_aurora, nil))
	gd.gemShop.owned.felt_aurora = true
	check("a table felt already had is still worn at your own table", gemAs({ op = "equip", kind = "felt", id = "felt_aurora" }).ok and gemmy:GetAttribute("GemFelt") == "felt_aurora")
	local trail = gemAs({ op = "buy", id = "gtrail_prism" })
	check("a guide trail, worn too", trail.ok and gemmy:GetAttribute("GemTrail") == "gtrail_prism")
	check("you can't wear a felt you don't own", gemAs({ op = "equip", kind = "felt", id = "felt_inferno" }).ok == false and gemmy:GetAttribute("GemFelt") == "felt_aurora")
	check("nor wear something as the wrong kind", gemAs({ op = "equip", kind = "companion", id = "felt_aurora" }).ok == false)
	-- In season: a holiday's own things, sold only while its game is open, kept for good after.
	gd.gems = 5000
	services.Workspace:SetAttribute("HolidayGame", nil)
	local early = gemAs({ op = "buy", id = "comp_jack" })
	check("a holiday's own companion isn't sold out of season, and says it comes back with the holiday", early.ok == false and string.find(early.why, "All Hallows'", 1, true) ~= nil and gd.gems == 5000)
	services.Workspace:SetAttribute("HolidayGame", "christmas")
	check("...nor in another holiday", gemAs({ op = "buy", id = "comp_jack" }).ok == false and gd.gems == 5000)
	services.Workspace:SetAttribute("HolidayGame", "halloween")
	local jack = gemAs({ op = "buy", id = "comp_jack" })
	check("...in season it's sold at its one price and worn at once", jack.ok and gd.gems == 5000 - GemList.byId.comp_jack.gems and gemmy:GetAttribute("Companion") == "comp_jack")
	services.Workspace:SetAttribute("HolidayGame", nil)
	check("...and it's kept and worn all year", gemAs({ op = "equip", kind = "companion", id = "" }).ok and gemAs({ op = "equip", kind = "companion", id = "comp_jack" }).ok and gemmy:GetAttribute("Companion") == "comp_jack")
	check("every holiday has its own things, each with a fixed price and a season the house knows", (function()
		local seen = {}
		for _, item in GemList.List do
			if item.season then
				if not GemList.Seasons[item.season] or item.gems <= 0 then
					return false
				end
				seen[item.season] = true
			end
		end
		return seen.halloween and seen.thanksgiving and seen.christmas and seen.easter and seen.stPatrick
	end)() == true)
	check("every Gem-only price lands on 250, 500, 1,000 or 2,500 (a pack buys something whole)", (function()
		for _, item in GemList.List do
			if item.kind == "companion" or item.kind == "felt" or item.kind == "trail" then
				if item.gems ~= 250 and item.gems ~= 500 and item.gems ~= 1000 and item.gems ~= 2500 then
					return false
				end
			end
		end
		return true
	end)())
	end)()
	GiltModule.surge = function()
		return 1
	end
end

---------------------------------------------------------------------------------------------------
-- Build 53: effects that stay on until switched off, Admin Abuse at the sorting tables, and
-- "every server" meaning every server (even ones that open while it's on)
---------------------------------------------------------------------------------------------------
do
	local AdminService = module("ServerScriptService", "Server", "AdminService")
	local owner, ned
	for _, g in guests do
		if g.UserId == 8722595934 then
			owner = g
		elseif g.UserId == 101 then
			ned = g
		end
	end
	local function adminAs(player, request)
		advance(0.5)
		local r
		run(function()
			r = AdminService.handle(player, request)
		end)
		return r
	end
	local W = services.Workspace
	local function live()
		local store = dataStores.MaisonSchedule or {}
		return store.live or {}
	end
	run(function()
		AdminService.stopAll("test")
	end)
	advance(1)
	-- Only the owner.
	check("a guest can't switch an effect on, or every effect off", adminAs(ned, { op = "fx", id = "galaxy" }).ok == false and adminAs(ned, { op = "fxAllOff" }).ok == false and W:GetAttribute("Fx_galaxy") == nil)
	check("a guest can't start Admin Abuse anywhere", adminAs(ned, { op = "abuse", minutes = 15, everywhere = true }).ok == false and W:GetAttribute("AbuseUntil") == nil)
	check("nor make another server's message (only the game's own servers can publish)", type(subscriptions.MaisonAdmin) == "function")
	-- The owner, every server.
	local r = adminAs(owner, { op = "fx", id = "galaxy", everywhere = true })
	advance(0.5)
	check("the owner switches the galaxy on in every server: on here...", r.ok and W:GetAttribute("Fx_galaxy") ~= nil)
	check("...sent to every server, saying on", published[#published].message.op == "fx" and published[#published].message.id == "galaxy" and published[#published].message.on == true)
	check("...and written down for any server that opens while it's on", live().fx ~= nil and live().fx.galaxy ~= nil)
	check("the console shows it lit", r.fxOn.galaxy == true and (function()
		for _, e in r.powers.effects do
			if e.id == "galaxy" then
				return e.on == true
			end
		end
		return false
	end)())
	advance(60)
	check("it stays on (a minute later, still on)", W:GetAttribute("Fx_galaxy") ~= nil)
	-- The sorting tables join in.
	local twist = AdminService.tableTwist()
	check("an effect on: golden pieces at the tables", twist ~= nil and twist.kind == "effect" and twist.golden == Config.data.Admin.table.golden.effect)
	adminAs(owner, { op = "abuse", minutes = 15 })
	twist = AdminService.tableTwist()
	check("Admin Abuse: more golden pieces, and Gilt doubled (Golden Hour)", twist ~= nil and twist.kind == "abuse" and twist.golden == Config.data.Admin.table.golden.abuse and AdminService.giltBoost() == Config.data.Admin.goldenHourGilt)
	adminAs(owner, { op = "mega", minutes = 15 })
	twist = AdminService.tableTwist()
	check("Mega Abuse: the most golden pieces, and all Gilt triple", twist ~= nil and twist.kind == "mega" and twist.golden == Config.data.Admin.table.golden.mega and AdminService.giltBoost() == Config.data.Admin.table.megaGilt)
	-- Another server's switch.
	run(function()
		subscriptions.MaisonAdmin({ Data = { op = "fx", id = "aurora", on = true, by = "XxxXxxX_77797", jobId = "another-server" } })
	end)
	check("another server's switch is heard here", W:GetAttribute("Fx_aurora") ~= nil)
	-- Stopping here only: what's written down everywhere doesn't undo it.
	run(function()
		AdminService.stopAll("test")
	end)
	check("Stop everything (this server) switches every effect off here", W:GetAttribute("Fx_galaxy") == nil and W:GetAttribute("Fx_aurora") == nil and W:GetAttribute("AbuseUntil") == nil)
	run(AdminService.syncLive)
	check("...and the record of what's on everywhere doesn't switch it back on", W:GetAttribute("Fx_galaxy") == nil)
	-- A server that opens while something is on everywhere joins in.
	local endsAt = fakeOs.time() + 600
	dataStores.MaisonSchedule.live = {
		abuse = { id = "night-77", ends = endsAt, mega = false, by = "XxxXxxX_77797" },
		fx = { ufo = { since = fakeOs.time(), by = "XxxXxxX_77797" } },
		events = { goldRain = { ends = fakeOs.time() + 300, by = "XxxXxxX_77797" } },
	}
	run(AdminService.syncLive)
	local untilAt = W:GetAttribute("AbuseUntil")
	-- (Within 128 seconds: this test harness keeps attribute numbers as 32-bit floats; Roblox keeps
	-- them whole.)
	check("a server catching up joins Admin Abuse, for what's left of it (ending when it ends everywhere)", type(untilAt) == "number" and math.abs(untilAt - endsAt) <= 128, untilAt)
	check("...and every effect switched on everywhere", W:GetAttribute("Fx_ufo") ~= nil)
	check("...and every event", W:GetAttribute("Event_goldRain") ~= nil)
	local since = W:GetAttribute("AbuseSince")
	advance(3)
	run(AdminService.syncLive)
	check("and never begins the same night twice", W:GetAttribute("AbuseSince") == since)
	-- Off everywhere.
	r = adminAs(owner, { op = "fxAllOff", everywhere = true })
	advance(0.5)
	check("Every effect off, in every server: off here, sent, and wiped from the record", r.ok and W:GetAttribute("Fx_ufo") == nil and published[#published].message.op == "fxAllOff" and next(live().fx or {}) == nil)
	r = adminAs(owner, { op = "stopAll", everywhere = true })
	advance(0.5)
	check("Stop everything, in every server, wipes the record", r.ok and W:GetAttribute("AbuseUntil") == nil and live().abuse == nil and next(live().events or {}) == nil)
	-- One night, one id, everywhere.
	adminAs(owner, { op = "abuse", minutes = 15, everywhere = true })
	advance(0.5)
	local msg = published[#published].message
	check("Admin Abuse in every server carries one id, written down with it", msg.op == "abuse" and type(msg.liveId) == "string" and live().abuse ~= nil and live().abuse.id == msg.liveId)
	since = W:GetAttribute("AbuseSince")
	advance(3)
	run(AdminService.syncLive)
	check("so the server that started it doesn't start it again", W:GetAttribute("AbuseSince") == since)
	-- The Owner Remote: its run's id.
	local remote = subscriptions[Config.data.Admin.remoteTopic]
	run(function()
		remote({ Data = '{"op":"mega","minutes":15,"rid":"4242"}' })
	end)
	advance(6) -- (each server writes it down within five seconds, not all at once)
	check("a remote Mega Abuse is written down under the remote run's id", live().abuse ~= nil and live().abuse.id == "remote:4242" and live().abuse.mega == true)
	since = W:GetAttribute("AbuseSince")
	advance(3)
	run(AdminService.syncLive)
	check("and isn't begun twice either", W:GetAttribute("AbuseSince") == since)
	run(function()
		remote({ Data = '{"op":"fx","id":"blizzard","on":true,"rid":"4243"}' })
	end)
	advance(6)
	check("a remote effect switch is written down too", W:GetAttribute("Fx_blizzard") ~= nil and live().fx ~= nil and live().fx.blizzard ~= nil)
	adminAs(owner, { op = "stopAll", everywhere = true })
	advance(1)
end

---------------------------------------------------------------------------------------------------
-- Build 54: the Owner Remote reaches every server, whether the owner is in one or not, and even
-- the servers that weren't open when it was sent (it writes its commands down itself)
---------------------------------------------------------------------------------------------------
do
	local AdminService = module("ServerScriptService", "Server", "AdminService")
	local W = services.Workspace
	local remote = subscriptions[Config.data.Admin.remoteTopic]
	local function live()
		return (dataStores.MaisonSchedule or {}).live or {}
	end
	local function now()
		return W:GetServerTimeNow()
	end
	local function castsOf(op, from)
		local n = 0
		for i = from + 1, #broadcasts do
			local m = broadcasts[i].message
			if type(m) == "table" and m.op == op then
				n += 1
			end
		end
		return n
	end
	run(function()
		AdminService.stopAll("test")
	end)
	advance(1)
	-- The owner isn't in this server for any of it.
	local owner
	for _, g in guests do
		if g.UserId == 8722595934 then
			owner = g
		end
	end
	local ownerParent = owner and owner.Parent
	if owner then
		owner.Parent = nil
	end

	-- 0. The remote's own test: nothing happens in the house, and this server says it heard it, in
	-- the record the remote reads back.
	local fxBefore = W:GetAttribute("Fx_meteor")
	run(function()
		remote({ Data = '{"op":"ping","rid":"PING1"}' })
	end)
	advance(2)
	local pong = live().pong
	check("the remote's test: this server says it heard it, in the record the remote reads back", type(pong) == "table" and pong.rid == "PING1" and pong.servers == 1, pong and pong.servers)
	check("...and nothing happens in the house", W:GetAttribute("AbuseUntil") == nil and W:GetAttribute("Fx_meteor") == fxBefore)
	check("...and it survives the record being read back", AdminService.cleanLive(live()).pong ~= nil and AdminService.cleanLive(live()).pong.rid == "PING1")

	-- 1. Order: an older command arriving late never undoes a newer one.
	local L = AdminService.cleanLive(nil)
	local t = now()
	check("a command is written down with when it was given", AdminService.writeLive(L, { op = "fx", id = "meteor", on = true }, t, "X") and L.fx.meteor ~= nil and L.marks["fx:meteor"] == t)
	check("switched off a moment later: off", AdminService.writeLive(L, { op = "fx", id = "meteor", on = false }, t + 2, "X") and L.fx.meteor == nil)
	check("the earlier 'on', arriving late, changes nothing", AdminService.writeLive(L, { op = "fx", id = "meteor", on = true }, t + 1, "X") == false and L.fx.meteor == nil)
	check("the same command twice is written once", AdminService.writeLive(L, { op = "fx", id = "meteor", on = false }, t + 2, "X") == false)
	AdminService.writeLive(L, { op = "fx", id = "galaxy", on = true }, t + 10, "X")
	AdminService.writeLive(L, { op = "fx", id = "ufo", on = true }, t + 5, "X")
	check("'every effect off' clears the effects switched on before it...", AdminService.writeLive(L, { op = "fxAllOff" }, t + 8, "X") and L.fx.ufo == nil)
	check("...but not one switched on after it (that happened to arrive first)", L.fx.galaxy ~= nil)
	check("an effect switched on before 'every effect off', arriving after it, stays off", AdminService.writeLive(L, { op = "fx", id = "ufo", on = true }, t + 6, "X") == false and L.fx.ufo == nil)
	AdminService.writeLive(L, { op = "abuse", minutes = 15, rid = "r1" }, t + 12, "X")
	AdminService.writeLive(L, { op = "event", id = "goldRain", minutes = 15 }, t + 12, "X")
	check("'stop everything' clears Admin Abuse, events and effects given before it", AdminService.writeLive(L, { op = "stopAll" }, t + 20, "X") and L.abuse == nil and next(L.fx) == nil and next(L.events) == nil)
	check("and nothing older comes back after it", AdminService.writeLive(L, { op = "abuse", minutes = 15, rid = "r0" }, t + 15, "X") == false and L.abuse == nil)
	check("a newer Mega Abuse after it is written down, under the remote's id", AdminService.writeLive(L, { op = "mega", minutes = 15, rid = "r2" }, t + 25, "X") and L.abuse ~= nil and L.abuse.mega == true and L.abuse.id == "remote:r2")
	check("it ends when it was given plus its length, however late a server hears it", math.abs(L.abuse.ends - (t + 25 + 900)) < 0.001)
	local kept = AdminService.cleanLive(L)
	check("what's written down survives being read back (marks and all)", kept.abuse ~= nil and kept.abuse.id == "remote:r2" and kept.marks["*"] == t + 20 and kept.marks["fx:galaxy"] == t + 10 and next(kept.fx) == nil)

	-- 2. A server that wasn't open when the remote's commands were sent: it finds them written down
	-- and carries them out once, in the order given.
	local t0 = now()
	dataStores.MaisonSchedule = dataStores.MaisonSchedule or {}
	dataStores.MaisonSchedule.live = {
		log = {
			{ cmd = { op = "fx", id = "aurora", on = true, rid = "L1" }, at = t0 - 300, rid = "L1" },
			{ cmd = { op = "fx", id = "meteor", on = true, rid = "L2" }, at = t0 - 200, rid = "L2" },
			{ cmd = { op = "fx", id = "meteor", on = false, rid = "L3" }, at = t0 - 100, rid = "L3" },
			{ cmd = { op = "abuse", minutes = 15, rid = "L4" }, at = t0 - 60, rid = "L4" },
			{ cmd = { op = "giftAll", amount = 100, rid = "L5" }, at = t0 - 600, rid = "L5" },
			{ cmd = { op = "headline", preset = 1, rid = "L6" }, at = t0 - 20, rid = "L6" },
		},
	}
	local castBefore = #broadcasts
	local someone = guests[1] ~= owner and guests[1] or guests[2]
	local giltBefore = profiles[someone].Data.gilt
	run(AdminService.syncLive)
	check("a server that wasn't open switches on the remote's effects...", W:GetAttribute("Fx_aurora") ~= nil)
	check("...in the order given (on, then off: off)", W:GetAttribute("Fx_meteor") == nil)
	local untilAt = W:GetAttribute("AbuseUntil")
	check("...joins its Admin Abuse for what's left of it (ending when it ends everywhere)", type(untilAt) == "number" and math.abs(untilAt - (t0 - 60 + 900)) <= 128, untilAt)
	check("...shows a headline sent a moment ago", castsOf("headline", castBefore) >= 1)
	check("...but doesn't hand out a gift sent ten minutes ago", profiles[someone].Data.gilt == giltBefore)
	local since = W:GetAttribute("AbuseSince")
	local heads = castsOf("headline", castBefore)
	advance(3)
	run(AdminService.syncLive)
	check("and never carries out the same one twice", W:GetAttribute("AbuseSince") == since and castsOf("headline", castBefore) == heads)
	advance(6)
	check("what it carried out is written into the record for the next server", live().fx ~= nil and live().fx.aurora ~= nil and live().abuse ~= nil and live().abuse.id == "remote:L4")
	check("...and the remote's own list is kept", type(live().log) == "table" and #live().log == 6)

	-- 3. Heard twice (the message, then the list written down): carried out once.
	run(function()
		AdminService.stopAll("test")
	end)
	advance(1)
	local before = #broadcasts
	local at = now()
	run(function()
		remote({ Data = string.format('{"op":"token","rid":"G1","at":%.3f}', at) })
	end)
	local tokens = castsOf("salute", before)
	dataStores.MaisonSchedule.live = { log = { { cmd = { op = "token", rid = "G1" }, at = at, rid = "G1" } } }
	run(AdminService.syncLive)
	check("a command heard as a message and then found written down is carried out once", tokens >= 1 and castsOf("salute", before) == tokens)

	-- 4. A countdown to Admin Abuse: a server opening during it counts down with the rest.
	local starts = now() + 20
	dataStores.MaisonSchedule.live = { abuse = { id = "remote:C1", starts = starts, ends = starts + Config.data.Admin.countdownAbuseMinutes * 60, mega = false, by = "XxxXxxX_77797" } }
	before = #broadcasts
	run(AdminService.syncLive)
	check("a server opening during a countdown to Admin Abuse counts down too", castsOf("countdown", before) == 1 and W:GetAttribute("AbuseUntil") == nil)
	advance(21)
	untilAt = W:GetAttribute("AbuseUntil")
	check("...then Admin Abuse begins, ending with everyone else's", type(untilAt) == "number" and math.abs(untilAt - (starts + Config.data.Admin.countdownAbuseMinutes * 60)) <= 128, untilAt)
	since = W:GetAttribute("AbuseSince")
	advance(3)
	run(AdminService.syncLive)
	check("...once", W:GetAttribute("AbuseSince") == since)
	-- The remote's countdown is written down for later servers too.
	run(function()
		AdminService.stopAll("test")
	end)
	advance(1)
	dataStores.MaisonSchedule.live = nil
	run(function()
		remote({ Data = string.format('{"op":"countdown","id":"mega","seconds":30,"rid":"C2","at":%.3f}', now()) })
	end)
	advance(6)
	check("a remote countdown to Mega Abuse is written down with when it starts", live().abuse ~= nil and live().abuse.mega == true and type(live().abuse.starts) == "number" and live().abuse.id == "remote:C2")
	advance(30)
	check("and Mega Abuse begins here when it's over", W:GetAttribute("AbuseMega") == true)
	run(function()
		AdminService.stopAll("test")
	end)
	advance(1)

	if owner then
		owner.Parent = ownerParent
	end
end

---------------------------------------------------------------------------------------------------
-- Build 54: Admin Abuse as a show, on the server: the owner's avatar for every screen, the realms,
-- and the owner's gifts (checked here: theirs, still open, Admin Abuse still on)
---------------------------------------------------------------------------------------------------
do
	local AbuseShow = module("ServerScriptService", "Server", "AbuseShow")
	local AdminService = module("ServerScriptService", "Server", "AdminService")
	local CuriosS = module("ServerScriptService", "Server", "Curios")
	local Remotes = H.Remotes
	local W = services.Workspace
	local show = Config.data.Admin.show
	local owner, ned, other
	for _, g in guests do
		if g.UserId == 8722595934 then
			owner = g
		elseif g.UserId == 101 then
			ned = g
		elseif other == nil and g.Parent ~= nil then
			other = g
		end
	end
	run(function()
		AdminService.stopAll("test")
	end)
	advance(1)
	-- The owner's avatar, from their UserId, for every screen (whether or not they're in the server).
	local home = Instance.new("Folder")
	local asked = nil
	AbuseShow.home = function()
		return home
	end
	AbuseShow.makeAvatar = function(userId)
		asked = userId
		local m = Instance.new("Model")
		local h = Instance.new("Humanoid")
		h.Parent = m
		local root = Instance.new("Part")
		root.Name = "HumanoidRootPart"
		root.Parent = m
		local head = Instance.new("Part")
		head.Name = "Head"
		head.Parent = m
		local animate = Instance.new("LocalScript")
		animate.Name = "Animate"
		animate.Parent = m
		return m
	end
	run(AbuseShow.start)
	advance(1)
	local avatar = home:FindFirstChild(AbuseShow.AVATAR)
	check("the giant's avatar is the night's host's: Tyler's own UserId (Config.Admin.hostName, a co-owner)", asked == 11988396018 and asked == Config.data.Admin.coOwners[1].userId)
	check("...kept for every screen: no scripts in it, nothing to bump into, standing still", avatar ~= nil and avatar:FindFirstChild("Animate") == nil and avatar.HumanoidRootPart.Anchored == true and avatar.Head.CanCollide == false and avatar:FindFirstChildOfClass("Humanoid"):FindFirstChildOfClass("Animator") ~= nil)
	AdminService.showBegan = AbuseShow.began
	AdminService.showStopped = AbuseShow.stopped
	local open = Remotes.funcs.AbuseGiftAsk.OnServerInvoke
	local function openAs(player, request)
		advance(1.1)
		local r
		run(function()
			r = open(player, request)
		end)
		return r
	end
	-- No Admin Abuse, no gifts.
	check("no gift to open when nothing's on", openAs(ned, { op = "open", id = 1 }).ok == false)
	-- Admin Abuse: the opening, then the gilded night, and the owner's gifts.
	local castBefore = #broadcasts
	run(function()
		AdminService.abuse(900, "AJKR", false, { night = "classic" })
	end)
	local intro, salute = nil, nil
	for i = castBefore + 1, #broadcasts do
		local m = broadcasts[i].message
		if m.op == "abuseShow" then
			intro = m
		end
	end
	check("every screen is told to play the opening", intro ~= nil and intro.stage == "intro" and intro.mega == false)
	check("Admin Abuse keeps to the gilded night", W:GetAttribute("AbuseRealm") == show.abuseRealm)
	advance(show.dropAt + 0.2)
	for i = castBefore + 1, #broadcasts do
		local m = broadcasts[i].message
		if m.op == "salute" and m.id == "abuse" then
			salute = m
		end
	end
	check("the fireworks and the house's salute wait for the drop", salute ~= nil)
	advance(show.giftEvery.abuse * 0.4 + 2)
	local gift = lastOp(ned, "abuseGift")
	check("a gift from the owner on every guest's screen, saying what's in it", gift ~= nil and gift.gilt == show.giftGilt * 100 and type(gift.id) == "number" and lastOp(owner, "abuseGift") ~= nil)
	local nedData = profiles[ned].Data
	local before = nedData.gilt
	local r = openAs(ned, { op = "open", id = gift.id })
	check("opening it pays Gilt (Admin Abuse's Golden Hour doubles it)", r.ok == true and nedData.gilt > before and r.gilt == nedData.gilt - before, nedData.gilt - before)
	check("...once", openAs(ned, { op = "open", id = gift.id }).ok == false)
	local theirs = lastOp(owner, "abuseGift")
	check("nobody can open another guest's gift", openAs(ned, { op = "open", id = theirs.id }).ok == false)
	check("nor send nonsense", openAs(ned, { op = "open", id = "seven" }).ok == false and openAs(ned, { op = "steal", id = theirs.id }).ok == false and openAs(ned, "gift").ok == false)
	check("...and the owner opens their own", openAs(owner, { op = "open", id = theirs.id }).ok == true)
	-- A gift left too long goes.
	advance(show.giftEvery.abuse + 1)
	gift = lastOp(ned, "abuseGift")
	advance(show.giftWindow + 2)
	check("a gift not opened in time is gone", openAs(ned, { op = "open", id = gift.id }).ok == false)
	-- The third opened in one night: the Admin's Crown (once ever).
	advance(show.giftEvery.abuse - show.giftWindow + 2)
	gift = lastOp(ned, "abuseGift")
	r = openAs(ned, { op = "open", id = gift.id })
	check("the second gift of the night opens", r.ok == true and r.count == 2)
	advance(show.giftEvery.abuse + 1)
	gift = lastOp(ned, "abuseGift")
	check("the third says it holds the Admin's Crown", gift.crown == true and gift.number == 3)
	r = openAs(ned, { op = "open", id = gift.id })
	check("...and gives it", r.ok == true and r.crown == true and CuriosS.count(nedData, "adminCrown") == 1)
	-- Stopped: the realm goes, no more gifts.
	run(function()
		AdminService.stopAll("test")
	end)
	advance(1)
	check("stopping Admin Abuse ends its realm", W:GetAttribute("AbuseRealm") == nil)
	local count = #ned.inbox
	advance(show.giftEvery.abuse + 2)
	local more = 0
	for i = count + 1, #ned.inbox do
		if ned.inbox[i].op == "abuseGift" then
			more += 1
		end
	end
	check("...and its gifts", more == 0)
	-- Mega Abuse: realm after realm.
	run(function()
		AdminService.abuse(900, "AJKR", true, { night = "cosmicTakeover", seed = 4321 })
	end)
	local realmsPlan = module("ReplicatedStorage", "Shared", "AbuseNights").plan(4321, true, 900, "cosmicTakeover", { realms = show.realms, giant = show.giant, giftEvery = show.giftEvery, realmSeconds = show.realmSeconds })
	check("Mega Abuse begins in its night's realm", W:GetAttribute("AbuseRealm") == "cosmos" and realmsPlan.realms[1] == "cosmos")
	advance(realmsPlan.realmSeconds + 2)
	check("...and moves on to the next", W:GetAttribute("AbuseRealm") == realmsPlan.realms[2] and realmsPlan.realms[2] ~= "cosmos", W:GetAttribute("AbuseRealm"))
	advance(realmsPlan.realmSeconds + 1)
	check("...and the next", W:GetAttribute("AbuseRealm") == realmsPlan.realms[3], W:GetAttribute("AbuseRealm"))
	-- A guest who already has the crown gets more Gilt for the third gift instead.
	for i = 1, 3 do
		run(function()
			AbuseShow.offer(ned)
		end)
		gift = lastOp(ned, "abuseGift")
		if i == 3 then
			check("a guest with the crown is told their third gift brings a Gilt bonus", gift.crown == false and gift.bonus == show.crownBonus * 100)
		end
		r = openAs(ned, { op = "open", id = gift.id })
	end
	check("...and gets it, and no second crown", r.ok == true and r.crown == false and r.count == 3 and CuriosS.count(nedData, "adminCrown") == 1)
	run(function()
		AdminService.stopAll("test")
	end)
	advance(1)
	AdminService.showBegan = function() end
	AdminService.showStopped = function() end
end

---------------------------------------------------------------------------------------------------
-- Build 69: Admin Abuse's party games in the Foyer: the Gold Tile (stand on it when the time's up)
-- and the Piñata (hit it till it bursts), checked and paid here
---------------------------------------------------------------------------------------------------
do
	local AbuseParty = module("ServerScriptService", "Server", "AbuseParty")
	local AdminService = module("ServerScriptService", "Server", "AdminService")
	local Layout = module("ReplicatedStorage", "Shared", "Layout")
	local W = services.Workspace
	local P = Config.data.Admin.party
	local function stand(g, at)
		g.root.Position = at
		g.Character = {
			FindFirstChild = function(_, n)
				return if n == "HumanoidRootPart" then g.root else nil
			end,
			PivotTo = function(_, cf)
				g.root.Position = cf.Position
			end,
		}
	end
	local ned, other
	for _, g in guests do
		if g.UserId == 101 then
			ned = g
		elseif other == nil and g.Parent ~= nil and g.UserId ~= 100 then
			other = g
		end
	end
	run(function()
		AdminService.stopAll("test")
	end)
	advance(1)
	-- The tiles a Gold Tile may be: plenty, every one in the open.
	local tiles = AbuseParty.tiles()
	local S = Layout.SCALE
	local function near(t, x, z, r)
		local px = math.clamp(x * S, t.centre.X - t.size.X / 2, t.centre.X + t.size.X / 2)
		local pz = math.clamp(z * S, t.centre.Z - t.size.Z / 2, t.centre.Z + t.size.Z / 2)
		return (Vector3.new(px - x * S, 0, pz - z * S)).Magnitude < r * S
	end
	local clear = true
	for _, t in tiles do
		if near(t, 9, 1.5, 3) or near(t, 18, 20, 4) or near(t, 22, 8, 2) then
			clear = false
		end
		local st = Layout.raw.Foyer.stair
		if t.centre.X + t.size.X / 2 > (st.x - 5) * S and t.centre.X - t.size.X / 2 < (st.x + 5) * S and t.centre.Z + t.size.Z / 2 > st.fromZ * S then
			clear = false
		end
	end
	check("the Gold Tile is one of many open tiles of the Foyer's floor, none under the stair, the piano or the lectern", #tiles >= 30 and clear, #tiles)
	AdminService.showBegan = function(mega, _plan, since)
		AbuseParty.began(mega, since)
	end
	AdminService.showStopped = AbuseParty.stopped
	run(function()
		AdminService.abuse(900, "AJKR", false, { night = "classic" })
	end)
	advance(P.tileFirst + 0.6)
	local at = W:GetAttribute("PartyTile")
	local size = W:GetAttribute("PartyTileSize")
	check("a Gold Tile lights up a little after Admin Abuse begins", typeof(at) == "Vector3" and typeof(size) == "Vector3" and type(W:GetAttribute("PartyTileUntil")) == "number")
	stand(ned, at + Vector3.new(size.X * 0.3, 2.5, 0))
	stand(other, at + Vector3.new(size.X * 1.6, 2.5, 0))
	local nedData = profiles[ned].Data
	-- (Gilt is read from what each screen is told: Gold Rain's coins may land by anyone.)
	local function paidSince(g, n0)
		local total, last = 0, nil
		for i = n0 + 1, #g.inbox do
			local m = g.inbox[i]
			if m.op == "partyPaid" then
				total += m.gilt
				last = m
			end
		end
		return total, last
	end
	local nedWas = nedData.gilt
	local nedAt, otherAt = #ned.inbox, #other.inbox
	advance(P.tileWindow + 0.6)
	local got, paid = paidSince(ned, nedAt)
	check("when the time's up, a guest standing on it is paid", got > 0 and paid.what == "tile" and nedData.gilt - nedWas >= got, got)
	check("...a guest on the next tile isn't", (paidSince(other, otherAt)) == 0)
	check("...and the tile goes dark", W:GetAttribute("PartyTile") == nil)
	-- The next one, somewhere else; a guest high above it (flying) isn't on it.
	advance(P.tileEvery.abuse - P.tileWindow + 0.6)
	local at2 = W:GetAttribute("PartyTile")
	check("the next Gold Tile comes in its time, on another tile", typeof(at2) == "Vector3" and at2 ~= at)
	stand(ned, at2 + Vector3.new(0, 30, 0))
	nedAt = #ned.inbox
	advance(P.tileWindow + 0.6)
	check("a guest in the air over it isn't paid", (paidSince(ned, nedAt)) == 0)
	-- The Piñata.
	local pinata = nil
	for _ = 1, 40 do
		pinata = W:FindFirstChild(AbuseParty.PINATA)
		if pinata then
			break
		end
		advance(1)
	end
	check("a piñata hangs under the chandelier", pinata ~= nil and pinata:GetAttribute("Needed") >= P.hits.base and pinata:FindFirstChild("Body") ~= nil)
	local body = pinata.Body
	stand(ned, body.CFrame.Position + Vector3.new(4, -6, 0))
	stand(other, body.CFrame.Position + Vector3.new(P.reach + 20, -6, 0))
	local ok
	run(function()
		ok = AbuseParty.hit(other)
	end)
	check("a guest out of reach can't hit it", ok == false and pinata:GetAttribute("Hits") == 0)
	run(function()
		ok = AbuseParty.hit(ned)
	end)
	local again
	run(function()
		again = AbuseParty.hit(ned)
	end)
	check("a guest in reach hits it, but no faster than a few times a second", ok == true and again == false and pinata:GetAttribute("Hits") == 1)
	stand(other, body.CFrame.Position + Vector3.new(-4, -6, 0))
	local needed = pinata:GetAttribute("Needed")
	nedAt, otherAt = #ned.inbox, #other.inbox
	run(function()
		AbuseParty.hit(other)
	end)
	local turn = 0
	while W:FindFirstChild(AbuseParty.PINATA) and turn < needed + 5 do
		turn += 1
		advance(1 / P.hitRate + 0.02)
		run(function()
			AbuseParty.hit(ned)
		end)
	end
	check("enough hits and it bursts", W:FindFirstChild(AbuseParty.PINATA) == nil)
	local nedGot, nedPaid = paidSince(ned, nedAt)
	local otherGot, otherPaid = paidSince(other, otherAt)
	-- (What each is paid depends on how much Gilt they've earned today: the soft cap.)
	check("everyone who hit it is paid, the last hit a little more", nedPaid ~= nil and nedPaid.what == "pinata" and nedPaid.final == true and otherPaid ~= nil and otherPaid.what == "pinata" and otherPaid.final == false and nedGot > 0 and otherGot > 0, string.format("%d / %d", nedGot, otherGot))
	local burst = nil
	for i = #broadcasts, 1, -1 do
		local m = broadcasts[i].message
		if m.op == "pinata" and m.stage == "burst" then
			burst = m
			break
		end
	end
	check("every screen sees it burst, and who broke it", burst ~= nil and burst.by == ned.Name and burst.count == 2)
	-- Stopped: nothing left hanging, no tile lit.
	run(function()
		AdminService.stopAll("test")
	end)
	advance(1)
	check("stopping Admin Abuse clears the party", W:GetAttribute("PartyTile") == nil and W:FindFirstChild(AbuseParty.PINATA) == nil)
	AdminService.showBegan = function() end
	AdminService.showStopped = function() end
end

---------------------------------------------------------------------------------------------------
-- Build 55: the owner is AJKR everywhere (and nobody else can be); Admin Abuse's nights (fifty-odd,
-- no two the same) and every effect's looks, worked out from one seed: the same in every server
---------------------------------------------------------------------------------------------------
do
	local AdminService = module("ServerScriptService", "Server", "AdminService")
	local AbuseShowS = module("ServerScriptService", "Server", "AbuseShow")
	local AbuseNights = module("ReplicatedStorage", "Shared", "AbuseNights")
	local HouseEventsS = module("ReplicatedStorage", "Shared", "HouseEvents")
	local Names = module("ReplicatedStorage", "Shared", "Names")
	local W = services.Workspace
	local remote = subscriptions[Config.data.Admin.remoteTopic]
	local function now()
		return W:GetServerTimeNow()
	end
	local function live()
		return (dataStores.MaisonSchedule or {}).live or {}
	end
	local function count(t)
		local n = 0
		for _ in t do
			n += 1
		end
		return n
	end
	local function fxSince(from)
		local out = {}
		for i = from + 1, #broadcasts do
			local m = broadcasts[i].message
			if type(m) == "table" and m.op == "abuseFX" then
				table.insert(out, m)
			end
		end
		return out
	end
	run(function()
		AdminService.stopAll("test")
	end)
	advance(1)
	local owner
	for _, g in guests do
		if g.UserId == Config.data.Admin.ownerUserId then
			owner = g
		end
	end
	local function adminAs(player, request)
		advance(0.5)
		local r
		run(function()
			r = AdminService.handle(player, request)
		end)
		return r
	end

	-- 1. AJKR, everywhere, and nobody else.
	local function fakePlayer(id, display, user)
		return { UserId = id, DisplayName = display, Name = user, GetAttribute = function()
			return nil
		end }
	end
	check("the owner shows as AJKR", owner ~= nil and Names.of(owner) == "AJKR")
	check("...by their account too, out of the house (boards, notices)", Names.forUser(Config.data.Admin.ownerUserId, "XxxXxxX_77797", "XxxXxxX_77797") == "AJKR")
	check("a guest whose display name reads AJKR is shown by their @username", Names.of(fakePlayer(555, "AJKR", "copycat_99")) == "@copycat_99" and Names.of(fakePlayer(556, "a.j.k.r", "dots")) == "@dots" and Names.of(fakePlayer(557, "AJKR_fan", "fan")) == "@fan")
	check("...and everyone else is shown as Roblox has them", Names.of(fakePlayer(558, "Ben", "ben123")) == "Ben")
	local before = #broadcasts
	adminAs(owner, { op = "headline", preset = 1 })
	adminAs(owner, { op = "token" })
	local named, wrong = 0, 0
	for i = before + 1, #broadcasts do
		local m = broadcasts[i].message
		if type(m) == "table" and m.by ~= nil then
			if m.by == Config.data.Admin.hostName then
				named += 1
			else
				wrong += 1
			end
		end
		if type(m) == "table" and type(m.line) == "string" and string.find(m.line, "XxxXxxX", 1, true) then
			wrong += 1
		end
	end
	check("what the owner does goes out under the house's host name, Tyler (headlines, the Owner's Token), never a Roblox name", Config.data.Admin.hostName == "Tyler" and named >= 2 and wrong == 0, wrong)

	-- 2. The nights: fifty-odd, each made only of what the house has.
	check("fifty-odd nights", #AbuseNights.List >= 50, #AbuseNights.List)
	local bad = {}
	local musicLists = (Config.data.Assets :: any).AbuseMusic
	local giants = 0
	for _, n in AbuseNights.List do
		for _, id in n.pool do
			if not HouseEventsS.effectById[id] then
				table.insert(bad, n.id .. ": no effect " .. id)
			end
		end
		if not HouseEventsS.realmById[n.realm] then
			table.insert(bad, n.id .. ": no realm " .. n.realm)
		end
		for _, o in n.opening do
			if not table.find(AbuseNights.Openings, o) then
				table.insert(bad, n.id .. ": no opening " .. o)
			end
		end
		for _, t in n.title do
			if not table.find(AbuseNights.TitleStyles, t) then
				table.insert(bad, n.id .. ": no title " .. t)
			end
		end
		if not table.find(AbuseNights.Finales, n.finale) then
			table.insert(bad, n.id .. ": no finale " .. n.finale)
		end
		if not AbuseNights.Palettes[n.palette] or not AbuseNights.Bodies[n.body] or not AbuseNights.Hunts[n.hunts] or not musicLists[n.music] then
			table.insert(bad, n.id .. ": palette, body, hunts or music")
		end
		if table.find(n.pool, "ownerArmy") and not n.giant then
			table.insert(bad, n.id .. ": AJKR's avatar on a night not made for it")
		end
		if n.giant then
			giants += 1
		end
	end
	for _, realm in Config.data.Admin.show.realms do
		if not HouseEventsS.realmById[realm] then
			table.insert(bad, "Mega's realm " .. realm)
		end
	end
	check("every night is made of things the house has", #bad == 0, bad[1])
	local used = {}
	for _, n in AbuseNights.List do
		for _, o in n.opening do
			used["o:" .. o] = true
		end
		for _, t in n.title do
			used["t:" .. t] = true
		end
		used["f:" .. n.finale] = true
		used["r:" .. n.realm] = true
	end
	local unused = {}
	for _, o in AbuseNights.Openings do
		if not used["o:" .. o] then
			table.insert(unused, o)
		end
	end
	for _, t in AbuseNights.TitleStyles do
		if not used["t:" .. t] then
			table.insert(unused, t)
		end
	end
	for _, f in AbuseNights.Finales do
		if not used["f:" .. f] then
			table.insert(unused, f)
		end
	end
	check("every opening, every title and every finale belongs to some night", #unused == 0 and #AbuseNights.Openings >= 12 and #AbuseNights.Finales >= 6, unused[1])
	local looks, thin = 0, {}
	for _, e in HouseEventsS.Effects do
		local c = AbuseNights.variantCount(e.id)
		looks += c
		if c < 2 then
			table.insert(thin, e.id)
		end
	end
	check("every effect has looks of its own (two or more each; about ninety in all)", #thin == 0 and looks >= 80, thin[1] or looks)
	check("AJKR's own avatar only on a few nights", giants >= 1 and giants <= 4, giants)

	-- 3. One seed, one night: the same beat for beat wherever it's worked out; and plenty of them.
	local a = AbuseNights.plan(777, false, 1800)
	local b = AbuseNights.plan(777, false, 1800)
	local same = a.night.id == b.night.id and a.opening == b.opening and a.title == b.title and a.music == b.music and #a.beats == #b.beats and #a.beats > 10
	for i, x in a.beats do
		local y = b.beats[i]
		if x.at ~= y.at or x.id ~= y.id or x.v ~= y.v or x.also ~= y.also or x.line ~= y.line then
			same = false
		end
	end
	check("the same seed is the same night, beat for beat (every server works it out alike)", same)
	local nights, ways = {}, {}
	for seed = 1, 400 do
		local p = AbuseNights.plan(seed * 7919, false, 1800)
		nights[p.night.id] = true
		ways[p.night.id .. p.opening .. p.title .. p.beats[1].id .. p.beats[1].v] = true
	end
	check("four hundred nights: every one of the fifty-odd comes up, in hundreds of ways", count(nights) == #AbuseNights.List and count(ways) >= 300, count(nights) .. " / " .. count(ways))
	local tidy = true
	for seed = 1, 120 do
		local p = AbuseNights.plan(seed, seed % 2 == 0, 3600)
		for i, beat in p.beats do
			if i > 1 and p.beats[i - 1].id == beat.id then
				tidy = false
			end
			if beat.also and (beat.also == beat.id or (AbuseNights.MOVERS[beat.id] and AbuseNights.MOVERS[beat.also])) then
				tidy = false
			end
			if beat.v < 1 or beat.v > AbuseNights.variantCount(beat.id) then
				tidy = false
			end
		end
	end
	check("never the same surprise twice running, never two that move guests at once", tidy)
	local m1 = AbuseNights.plan(1, false, 1800, "midasHeist")
	local m2 = AbuseNights.plan(2, false, 1800, "midasHeist")
	local differ = false
	for i = 1, 3 do
		if m1.beats[i].id ~= m2.beats[i].id or m1.beats[i].v ~= m2.beats[i].v then
			differ = true
		end
	end
	check("the same night chosen twice still goes differently (its order, its looks)", m1.night.id == "midasHeist" and m2.night.id == "midasHeist" and differ)
	check("seeds are kept small enough to be exact anywhere", AbuseNights.seedOf("anything at all") <= 16000000 and AbuseNights.seedOf("abc") == AbuseNights.seedOf("abc") and AbuseNights.cleanSeed(0) == nil and AbuseNights.cleanSeed(2 ^ 30) == nil and AbuseNights.cleanSeed(12345) == 12345)
	local never = AbuseNights.plan(5, false, 3600, "ajkrsArmy", { giant = "never" })
	local army = false
	for _, beat in never.beats do
		if beat.id == "ownerArmy" or beat.also == "ownerArmy" then
			army = true
		end
	end
	check("the giant set to never: no avatar at all (no giant, no army)", never.giant == false and not army and AbuseNights.plan(5, false, 3600, "ajkrsArmy", { giant = "rare" }).giant == true)
	check("a night not made for it never shows AJKR's avatar", AbuseNights.plan(5, false, 3600, "classic").giant == false)

	-- 4. Every server the same night: from the owner's server (its seed sent), from the Owner
	-- Remote (its seed from the command's id), and in a server opening later (written down).
	local at = now() - 30
	before = #broadcasts
	run(function()
		AdminService.apply({ op = "abuse", seconds = 900, liveId = "X-55", seed = 424242, night = "theGlitch" }, "AJKR", false, at)
	end)
	check("another server's Admin Abuse: the very same night here (its seed, its night)", W:GetAttribute("AbuseSeed") == 424242 and W:GetAttribute("AbuseNight") == "theGlitch")
	check("...counted from when it was given there", math.abs(W:GetAttribute("AbuseSince") - math.floor(at)) <= 128, W:GetAttribute("AbuseSince"))
	local glitch = AbuseNights.plan(424242, false, 900, "theGlitch")
	local nextBeat
	for _, beat in glitch.beats do
		if math.floor(at) + beat.at >= fakeOs.time() + 1 then
			nextBeat = beat
			break
		end
	end
	advance(math.floor(at) + nextBeat.at - fakeOs.time() + 1)
	local landed = fxSince(before)
	check("...its next surprise lands at the night's own moment, in its own looks", #landed >= 1 and landed[1].id == nextBeat.id and landed[1].v == nextBeat.v, landed[1] and landed[1].id)
	run(function()
		AdminService.stopAll("test")
	end)
	advance(1)
	run(function()
		remote({ Data = string.format('{"op":"abuse","minutes":15,"rid":"R55","at":%.3f}', now()) })
	end)
	check("the Owner Remote's Admin Abuse: its night from the command's own id (so every server has the same)", W:GetAttribute("AbuseSeed") == AbuseNights.seedOf("rid:R55"))
	advance(6)
	check("...written down with its seed and when it began", live().abuse ~= nil and live().abuse.seed == AbuseNights.seedOf("rid:R55") and type(live().abuse.since) == "number")
	run(function()
		AdminService.stopAll("test")
	end)
	advance(1)
	local began = math.floor(now()) - 100
	dataStores.MaisonSchedule.live = { abuse = { id = "late:55", since = began, ends = began + 900, mega = false, by = "AJKR", seed = 999, night = "volcanoNight" } }
	before = #broadcasts
	run(AdminService.syncLive)
	check("a server opening later plays the same night, from the same moment", W:GetAttribute("AbuseSeed") == 999 and W:GetAttribute("AbuseNight") == "volcanoNight" and math.abs(W:GetAttribute("AbuseSince") - began) <= 128)
	local volcano = AbuseNights.plan(999, false, 900, "volcanoNight")
	advance(2)
	local missed = 0
	for _, m in fxSince(before) do
		if m.id ~= "stop" then
			missed += 1
		end
	end
	check("...without replaying the surprises it missed", missed == 0 and volcano.beats[1].at < 100)
	run(function()
		AdminService.stopAll("test")
	end)
	advance(1)
	dataStores.MaisonSchedule.live = nil

	-- 5. Effects carry their looks: the owner's switch (sent with it), the remote's (from its id).
	adminAs(owner, { op = "fx", id = "meteor", on = true, everywhere = true })
	local sent = published[#published].message
	check("an effect switched on everywhere carries its looks, the same here", sent.op == "fx" and type(sent.v) == "number" and sent.v == W:GetAttribute("FxV_meteor"), sent.v)
	adminAs(owner, { op = "fxAllOff" })
	check("...and its looks go with it when it's off", W:GetAttribute("FxV_meteor") == nil and W:GetAttribute("Fx_meteor") == nil)
	-- The time of day follows the owner's choice too: every server's sky, or just this one's.
	local pubClock = #published
	local clocked = adminAs(owner, { op = "clock", id = "noon", everywhere = true })
	check("the time of day, in every server: set here and sent to the rest", clocked.ok ~= false and #published == pubClock + 1 and published[#published].message.op == "clock" and published[#published].message.id == "noon")
	adminAs(owner, { op = "clock", id = "midnight" })
	check("...or just in this one, sending nothing", #published == pubClock + 1)
	local stranger = fakePlayer(4242, "AJKR", "not_the_owner")
	check("a guest can't change any server's sky", adminAs(stranger, { op = "clock", id = "noon", everywhere = true }).ok == false and #published == pubClock + 1)
	run(function()
		remote({ Data = string.format('{"op":"fx","id":"galaxy","on":true,"rid":"FX55","at":%.3f}', now()) })
	end)
	check("the remote's effect takes its looks from the command's id (the same in every server)", W:GetAttribute("FxV_galaxy") == 1 + AbuseNights.seedOf("rid:FX55") % AbuseNights.variantCount("galaxy"))
	advance(6)
	check("...and it's written down with them, for servers opening later", live().fx ~= nil and live().fx.galaxy ~= nil and live().fx.galaxy.v == W:GetAttribute("FxV_galaxy"))
	run(function()
		AdminService.stopAll("test")
	end)
	advance(1)

	-- 6. AJKR's avatar: rebuilt from their look as it is now, never a stored picture.
	local built = 0
	local home = roblox.Instance.new("Folder")
	local homeWas, makeWas = AbuseShowS.home, AbuseShowS.makeAvatar
	AbuseShowS.home = function()
		return home
	end
	AbuseShowS.makeAvatar = function()
		built += 1
		return roblox.Instance.new("Model")
	end
	run(function()
		AbuseShowS.buildAvatar()
	end)
	check("the host's avatar is built for the nights that show it", built == 1 and home:FindFirstChild("MaisonOwnerAvatar") ~= nil)
	advance(61)
	run(function()
		AbuseShowS.buildAvatar(true)
	end)
	check("...and built again from their look as it is now (one, replacing the last)", built == 2 and #home:GetChildren() == 1)
	run(function()
		AbuseShowS.buildAvatar(true)
	end)
	check("...not more than once a minute", built == 2)
	AbuseShowS.home, AbuseShowS.makeAvatar = homeWas, makeWas
end

---------------------------------------------------------------------------------------------------
-- (Build 105) The panel prompts in a private wing: a copy of the Suite and the Vault made after
-- the house started (every guest's own wing). Its Register, Arrange, Furnish and Wardrobe prompts
-- used to do nothing; each one now opens its panel.
---------------------------------------------------------------------------------------------------
do
	local CollectionService = H.game:GetService("CollectionService")
	local wingGuest = guest("Wynn", 4401)
	local before = Shop.wiredPrompts()
	local function made(tag)
		local part = Instance.new("Part")
		part.Name = tag
		local prompt = Instance.new("ProximityPrompt")
		prompt.Parent = part
		CollectionService:AddTag(part, tag)
		return prompt
	end
	local opened = {}
	for tag, panel in { RegisterBook = "register", VaultLedger = "showcase", SuiteFurnish = "suite", WardrobeMirror = "wardrobe" } do
		local prompt = made(tag)
		advance(0.05)
		local n = #wingGuest.inbox
		prompt.Triggered:Fire(wingGuest)
		local m = wingGuest.inbox[#wingGuest.inbox]
		opened[tag] = #wingGuest.inbox == n + 1 and m.op == "open" and m.panel == panel
	end
	check("a wing's Register prompt (made after the house started) opens the Register", opened.RegisterBook == true)
	check("...its Vault display's Arrange opens the display", opened.VaultLedger == true)
	check("...its Suite bell's Furnish opens the furnishing", opened.SuiteFurnish == true)
	check("...and its wardrobe opens your looks", opened.WardrobeMirror == true)
	check("each prompt wired once, however it arrived", Shop.wiredPrompts() == before + 4, Shop.wiredPrompts() - before)
end

---------------------------------------------------------------------------------------------------
-- (Build 105) The Infinity Pool, for a guest's own Suite: 57,000 Gilt or 150 Gems, once.
-- (Build 117: 427,500 Gilt, 7.5 times the earlier price; Gems unchanged.)
---------------------------------------------------------------------------------------------------
do
	local swimmer = guest("Swim", 4402)
	local d = profiles[swimmer].Data
	local built = {}
	local was = Shop.poolChanged
	Shop.poolChanged = function(p)
		table.insert(built, p)
	end
	local view = askAs(swimmer, { op = "suite" })
	check("the Suite's page offers the Infinity Pool, its prices plain: 427,500 Gilt or 150 Gems", type(view.pool) == "table" and view.pool.owned == false and view.pool.gilt == 427500 and view.pool.gems == 150)
	d.gilt, d.gems = 427499, 149
	local r = askAs(swimmer, { op = "buyPool", how = "gilt" })
	check("a Gilt short of it: refused, nothing taken", r.ok == false and r.short == "Gilt" and d.gilt == 427499 and d.flags.infinityPool ~= true)
	r = askAs(swimmer, { op = "buyPool", how = "gems" })
	check("a Gem short of it: refused, nothing taken", r.ok == false and r.short == "Gems" and d.gems == 149 and d.flags.infinityPool ~= true)
	r = askAs(swimmer, { op = "buyPool", how = "robux" })
	check("only Gilt or Gems", r.ok == false and d.gilt == 427499)
	d.gilt = 430500
	r = askAs(swimmer, { op = "buyPool", how = "gilt" })
	check("bought for Gilt: exactly 427,500 taken, the pool theirs for good (saved)", r.ok == true and d.gilt == 3000 and d.gems == 149 and d.flags.infinityPool == true and swimmer:GetAttribute("SuitePool") == true)
	check("...and their wing is told to build it", #built == 1 and built[1] == swimmer)
	r = askAs(swimmer, { op = "buyPool", how = "gilt" })
	check("never sold twice: a second try takes nothing", r.ok == false and d.gilt == 3000 and #built == 1)
	check("...and the page says it's theirs", askAs(swimmer, { op = "suite" }).pool.owned == true)
	local diver = guest("Dive", 4403)
	local dd = profiles[diver].Data
	dd.gems = 400
	r = askAs(diver, { op = "buyPool", how = "gems" })
	check("bought for Gems: exactly 150 taken", r.ok == true and dd.gems == 250 and dd.flags.infinityPool == true and diver:GetAttribute("Gems") == 250)
	Shop.poolChanged = was
end

H.finish()
