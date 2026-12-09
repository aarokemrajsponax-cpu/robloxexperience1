--!strict
-- The Boutique and the money (§12, Appendix I). Robux buys style, never score. Every price is
-- read live from Roblox. The rotating shelves sell through one developer product per price tier:
-- the guest chooses a piece, the server keeps that choice in their saved profile, and the receipt
-- grants it. Gifts go to another guest in the house and the Concierge hands them over. Gilt buys
-- the house's own pieces; it is earned by playing or bought in purses.
--
-- What each product is, costs and gives lives in Shared/ProductConfig; receipts, the purchase
-- ledger and prompts are server/Purchases. This module registers the grant handlers for the
-- Boutique's products (each one a transaction: see Purchases/Grants) and answers the Boutique's
-- requests (through RemoteGuard, like every remote).

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Names = require(ReplicatedStorage.Shared.Names)
local Boutique = require(ReplicatedStorage.Shared.Boutique)
local Config = require(ReplicatedStorage.Shared.Config)
local GiltScale = require(ReplicatedStorage.Shared.Fortune)
local ProductConfig = require(ReplicatedStorage.Shared.ProductConfig)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Trophies = require(ReplicatedStorage.Shared.Trophies)
local Standing = require(ReplicatedStorage.Shared.Standing)
local Salutes = require(ReplicatedStorage.Shared.Salutes)
local Suite = require(ReplicatedStorage.Shared.Suite)
local Wardrobe = require(ReplicatedStorage.Shared.Wardrobe)
local Seasons = require(ReplicatedStorage.Shared.Seasons)

local Analytics = require(script.Parent.Analytics)
local BlackCard = require(script.Parent.BlackCard)
local CircleService = require(script.Parent.CircleService)
local SaluteService = require(script.Parent.SaluteService)
local Social = require(script.Parent.Social)
local Dressing = require(script.Parent.Dressing)
local FestService = require(script.Parent.FestService)
local Gilt = require(script.Parent.Gilt)
local Income = require(script.Parent.Income)
local IncomeRules = require(ReplicatedStorage.Shared.Income)
local LedgerService = require(script.Parent.LedgerService)
local Profiles = require(script.Parent.Profiles)
local RemoteGuard = require(script.Parent.RemoteGuard)
local Season = require(script.Parent.Season)
local Catalog = require(script.Parent.Purchases.Catalog)
local Grants = require(script.Parent.Purchases.Grants)
local Perks = require(script.Parent.Purchases.Perks)
local PriceLevels = require(script.Parent.Purchases.PriceLevels)
local Store = require(script.Parent.Purchases.Store)

local Shop = {}

-- The Register's view of a guest (set by Main).
Shop.register = function(_data: Profiles.Data): any
	return nil
end

-- The Concierge's handover of a gift (set by Main).
Shop.handOver = function(_recipient: Player, _from: string, _itemName: string) end

-- A Golden Hour a guest bought for everyone in the house (set by Main: the owner's event).
Shop.goldenHour = function(_buyer: Player, _seconds: number) end

local shopEvent = Remotes.event("Shop")

-- Developer products are found by their names in Creator Hub (Purchases/Catalog).
Shop.discover = Catalog.discover

-- Roblox's price for a catalog key, or nil when it isn't on sale.
local function price(key: string): number?
	return Catalog.price(key)
end

-- Testing in Studio (a live server never is).
local function studio(): boolean
	return game:GetService("RunService"):IsStudio()
end

local function tierKey(item: Wardrobe.Item): string?
	if not item.robux then
		return nil
	end
	return "tier" .. tostring(Wardrobe.tierFor(item.robux))
end

-- A Boutique piece's price in Gilt (every piece on the shelves can be bought with Gilt too), or
-- nil for pieces that aren't sold that way.
local function giltAlt(item: Wardrobe.Item): number?
	if item.source == "boutique" and item.robux then
		-- (Build 104: at the house's Gilt scale, so a piece keeps its worth as Gilt flows faster.)
		return GiltScale.price(item.robux * Config.data.Gilt.perRobux * GiltScale.scale())
	end
	return nil
end
-- (For tests: the same price, read from outside.)
function Shop.giltAltFor(item: Wardrobe.Item): number?
	return giltAlt(item)
end

-- (Build 105) A house piece's own Gilt price (the pieces sold only for Gilt, or for a standing),
-- at the house's Gilt scale like everything it pays: nil for one with no Gilt price.
local function giltPrice(item: Wardrobe.Item): number?
	return if type(item.gilt) == "number" then GiltScale.price(GiltScale.scaled(item.gilt :: number)) else nil
end
Shop.giltPriceOf = giltPrice

local function standingOf(data: Profiles.Data): string
	return (Standing.of(data.nights.count, data.stats.rounds))
end

local function inFirstWeek(data: Profiles.Data): boolean
	return data.firstVisit > 0 and os.time() - data.firstVisit <= ProductConfig.byKey.introduction.Rules.FirstDays * 86400
end

local function introductionItems(): { Wardrobe.Item }
	local out = {}
	for _, item in Wardrobe.all do
		if item.source == "introduction" then
			table.insert(out, item)
		end
	end
	return out
end

local function introductionReady(): boolean
	for _, item in introductionItems() do
		if not Wardrobe.deliverable(item) then
			return false
		end
	end
	return true
end

-- What a guest's screen needs about themselves.
local function mine(data: Profiles.Data): { [string]: any }
	local owned = {}
	for id in data.owned do
		table.insert(owned, id)
	end
	local ledger = LedgerService.view(data)
	return {
		op = "state",
		owned = owned,
		equipped = data.equipped,
		gilt = data.gilt,
		goldKey = data.goldKey,
		doubleGilt = data.doubleGilt,
		blackCard = { held = data.blackCard.active, offered = BlackCard.offered() },
		suite = data.suite,
		credits = data.credits,
		ledger = { page = ledger.page, pages = ledger.pages, progress = ledger.progress, leather = ledger.leather, term = ledger.term },
	}
end

-- Called after a guest's state goes to their screen (set by Main: friends visiting their Suite
-- see it change too).
Shop.pushed = function(_player: Player) end
-- (Build 105) A guest's Infinity Pool was just bought (set by Main: server/Wings builds it).
Shop.poolChanged = function(_player: Player) end

function Shop.push(player: Player)
	local data = Profiles.get(player)
	if data then
		shopEvent:FireClient(player, mine(data))
		Shop.pushed(player)
	end
end

-- A piece as the guest's screen shows it.
local function card(item: Wardrobe.Item, data: Profiles.Data): { [string]: any }
	local key = tierKey(item)
	local robux = if key and item.source ~= "gilt" and item.source ~= "standing" then price(key) else nil
	local locked = item.standing ~= nil and not Standing.atLeast(data.nights.count, data.stats.rounds, item.standing)
	return {
		id = item.id,
		name = item.name,
		kind = item.kind,
		kindName = Wardrobe.KindNames[item.kind],
		rarity = item.rarity,
		limited = item.source == "season",
		line = item.line,
		robux = robux,
		gilt = giltPrice(item),
		giltAlt = giltAlt(item),
		standing = item.standing,
		locked = locked,
		owned = Dressing.canWear(data, item),
		style = item.style,
		-- (Build 127) An outfit piece's part of the body, and whether it's on now.
		slot = if item.kind == "look" then Wardrobe.slotOf(item) else nil,
		worn = Dressing.wearing(data, item),
	}
end

-- One-time products a guest already holds aren't offered again.
local function holds(data: Profiles.Data, entry: ProductConfig.Entry): boolean
	if entry.Handler == "doubleGilt" then
		return data.doubleGilt
	elseif entry.Handler == "goldKey" then
		return data.goldKey
	elseif entry.Handler == "butler" then
		return (data :: any).butler == true
	elseif entry.Handler == "velocity" then
		return data.perks.velocity
	elseif entry.Key == "grandPrixGarage" then
		return data.perks.garage == true
	end
	return false
end

-- What the guest's screen shows under an offer, beyond its line (time left, a place in line).
local function status(state: { [string]: any }, entry: ProductConfig.Entry): string?
	if entry.Handler == "luck" and state.luck and state.luck.remaining > 0 then
		return string.format("Active: %d minutes of play left", math.ceil(state.luck.remaining / 60))
	elseif entry.Handler == "rain" and state.rain and state.rain.held > 0 then
		return "Your rain is waiting its turn"
	elseif entry.Handler == "decree" and state.decree and state.decree.held > 0 then
		return string.format("You hold %d decree%s", state.decree.held, if state.decree.held == 1 then "" else "s")
	end
	return nil
end

-- The offers, as the Boutique's first page and the Shop key show them: the catalog's offers
-- (ProductConfig UX.Offer) in its order, only what's on sale, never what's already held. A
-- product that can't be bought just now says why instead of hiding.
-- (Build 128) A Robux Gilt purse's Gilt for this guest now: so many hours of their own earning, or
-- the purse's own figure if that's more. The most shown to them in the last half hour is kept, so
-- a purse never pays less than the guest saw before they bought it.
local quoted: { [Player]: { [string]: { amount: number, at: number } } } = setmetatable({}, { __mode = "k" }) :: any
function Shop.purseAmount(player: Player, data: Profiles.Data, key: string): number
	local e = ProductConfig.byKey[key]
	local floor = if e and type(e.Reward.Amount) == "number" then e.Reward.Amount :: number else 0
	local amount = Income.hours(data, IncomeRules.purseHours(key), floor)
	local mine = quoted[player]
	if not mine then
		mine = {}
		quoted[player] = mine
	end
	local q = mine[key]
	if q and os.time() - q.at <= 1800 and q.amount > amount then
		return q.amount
	end
	mine[key] = { amount = amount, at = os.time() }
	return amount
end

function Shop.offers(player: Player, data: Profiles.Data): { { [string]: any } }
	local out = {}
	local entries = {}
	for _, e in ProductConfig.List do
		if e.UX.Offer then
			table.insert(entries, e)
		end
	end
	table.sort(entries, function(a, b)
		return a.UX.Order < b.UX.Order
	end)
	local state = Perks.state(player, data)
	for _, e in entries do
		local sell = Store.sellable(e.Key)
		if not sell or holds(data, e) then
			continue
		end
		local o: { [string]: any } = {
			key = e.Key,
			name = e.UX.DisplayName,
			line = e.UX.Line,
			price = price(sell),
			category = e.UX.Category,
			action = e.UX.Action,
			status = status(state, e),
		}
		local hours = IncomeRules.purseHours(e.Key)
		if hours > 0 then
			local amount = Shop.purseAmount(player, data, e.Key)
			o.gilt = amount
			o.line = string.format("%s Gilt, at once: %s of your own earning, or the purse's own %s if that's more.", Gilt.format(amount), if hours == 1 then "an hour" else string.format("%d hours", hours), Gilt.format(e.Reward.Amount))
		end
		if e.Key == "doubleGilt" then
			o.best = true
		elseif e.Key == "giltPurse2" then
			o.best = data.doubleGilt
		end
		if e.UX.Action == "prompt" then
			local check = Store.eligibility[sell]
			if check then
				local ok, why = check(player, data)
				if not ok then
					o.disabled = true
					o.why = why
				end
			end
		end
		table.insert(out, o)
	end
	return out
end


-- (Build 96) The Brainrot Market's page in a guest's record: what they've had from today's four.
local function marketPage(data: Profiles.Data): { day: number, bought: { [string]: boolean } }
	local d = data :: any
	local today = Boutique.day()
	if type(d.brainrotMarket) ~= "table" or d.brainrotMarket.day ~= today or type(d.brainrotMarket.bought) ~= "table" then
		d.brainrotMarket = { day = today, bought = {} }
	end
	return d.brainrotMarket
end

-- Today's four, as the Boutique shows them (the price is the server's own).
local function marketView(data: Profiles.Data): { { [string]: any } }
	local CurioList = require(ReplicatedStorage.Shared.Curios)
	local BrainrotList = require(ReplicatedStorage.Shared.Brainrots)
	local page = marketPage(data)
	local out = {}
	for _, m in Boutique.market() do
		local c = CurioList.byId[m.id]
		if c then
			table.insert(out, {
				id = m.id,
				name = c.name,
				line = c.line,
				glyph = c.glyph,
				accent = c.accent,
				rarity = m.rarity,
				colour = c.colour,
				gilt = m.gilt,
				rate = BrainrotList.rate(m.id, 1, nil),
				bought = page.bought[m.id] == true,
			})
		end
	end
	return out
end

-- Buys one of today's four for Gilt: the exact one shown, at its fixed price, once a day each.
local function buyMarket(player: Player, data: Profiles.Data, id: string): { [string]: any }
	local cost = Boutique.marketPrice(id)
	local CurioList = require(ReplicatedStorage.Shared.Curios)
	local c = CurioList.byId[id]
	if not cost or not c then
		return { ok = false, why = "That brainrot isn't at the Market today." }
	end
	local page = marketPage(data)
	if page.bought[id] then
		return { ok = false, why = "You've had this one from today's Market. New brainrots come at midnight (UTC)." }
	end
	if data.gilt < cost then
		return { ok = false, short = "Gilt", why = string.format("Insufficient Gilt: %s more.", Gilt.format(cost - data.gilt)) }
	end
	data.gilt -= cost
	page.bought[id] = true
	Analytics.sink(player, "Gilt", cost, data.gilt, "market_" .. id)
	local Curios = require(script.Parent.Curios)
	Curios.give(player, data, id, 1, "market")
	Curios.push(player)
	Gilt.changed(player)
	Shop.push(player)
	return { ok = true, notice = { title = c.name, line = "It's yours: in your collection, and in your squad if there's a place for it." } }
end

-- The Gem Shop's auras, titles and companions, shown in the Boutique too (bought through the Gem
-- Shop's own counter: GemAsk). Only what's on sale now.
local function gemPicks(data: Profiles.Data): { [string]: any }
	local GemList = require(ReplicatedStorage.Shared.GemShop)
	local s = require(script.Parent.GemShop).shop(data)
	local open = Workspace:GetAttribute("HolidayGame")
	local out = {}
	for _, item in GemList.List do
		if (item.kind == "aura" or item.kind == "title" or item.kind == "companion") and GemList.onSale(item, if type(open) == "string" then open else nil) then
			table.insert(out, { id = item.id, name = item.name, kind = item.kind, gems = item.gems, glyph = item.glyph, line = item.line, owned = s.owned[item.id] == true, worn = (s :: any)[item.kind] == item.id, colour = item.style.colour or item.style.glow })
		end
	end
	return { gems = data.gems, items = out }
end

local function shelves(player: Player, data: Profiles.Data): { [string]: any }
	local season = Season.current()
	local offers = Shop.offers(player, data)
	local shown = {}
	for _, o in offers do
		table.insert(shown, o.key)
	end
	Store.impressions(player, shown)
	local function cards(list: { Wardrobe.Item }): { { [string]: any } }
		local out = {}
		for _, item in list do
			table.insert(out, card(item, data))
		end
		return out
	end
	local seasonPieces = {}
	for _, item in Wardrobe.seasonPieces(season.id) do
		if Wardrobe.deliverable(item) then
			table.insert(seasonPieces, item)
		end
	end
	local guests = {}
	for _, other in Players:GetPlayers() do
		if other ~= player and Profiles.get(other) then
			table.insert(guests, { userId = other.UserId, name = Names.of(other) })
		end
	end
	local ledger = LedgerService.view(data)
	local intro = nil
	if not data.introduction and inFirstWeek(data) and introductionReady() and Catalog.enabled("introduction") then
		intro = { price = price("introduction"), items = cards(introductionItems()) }
	end
	return {
		always = cards(Boutique.always()),
		salutes = (function()
			local out = {}
			local open = Workspace:GetAttribute("HolidayGame")
			for _, s in Salutes.List do
				-- (A holiday's own salute is offered in its season only.)
				if not Salutes.offered(s, if type(open) == "string" then open else nil) then
					continue
				end
				local key = "salute_" .. s.id
				local ready = Catalog.enabled(key)
				-- The price is Roblox's own once the product exists; until then, the price to
				-- set on it. In Studio a salute not yet on sale can be previewed (free, there only).
				table.insert(out, { id = s.id, name = s.name, line = s.line, price = price(key) or s.robux, ready = ready, preview = not ready and studio() })
			end
			return out
		end)(),
		saluteWaiting = SaluteService.waiting(),
		today = cards(Boutique.today()),
		featured = cards(Boutique.featured()),
		season = { id = season.id, name = season.name, price = price("season"), pieces = cards(seasonPieces) },
		gilt = cards(Wardrobe.giltPool()),
		goldKey = { owned = data.goldKey, studio = studio(), price = (function(): number?
			local sell = Store.sellable("goldKey")
			return if sell then price(sell) else nil
		end)(), giftPrice = price("goldKeyGift"), giftable = Catalog.enabled("goldKeyGift") },
		ledger = {
			view = ledger,
			price = if ledger.leather then nil else price("ledger"),
		},
		introduction = intro,
		offers = offers,
		-- (Build 96) Boosters for Gilt, the Brainrot Market, auras and titles, and when the
		-- shelves turn (00:00 UTC: a real time, the same in every server).
		boosters = require(script.Parent.Boosters).state(player, data),
		market = marketView(data),
		gemPicks = gemPicks(data),
		turnsIn = Boutique.secondsToTurn(),
		day = Boutique.day(),
		guests = guests,
		standing = standingOf(data),
		balance = data.gilt,
		credits = data.credits,
	}
end

---------------------------------------------------------------------------------------------------
-- Granting (each handler runs inside a receipt, as one transaction: see Purchases/Grants)
---------------------------------------------------------------------------------------------------
local function own(player: Player, data: Profiles.Data, item: Wardrobe.Item)
	data.owned[item.id] = true
	-- A Suite piece goes straight into its spot when the spot is empty: bought, and there it is.
	local spotId = Suite.spotOf(item)
	local spot = if spotId then Suite.byId[spotId] else nil
	if spotId and spot and (data.suite :: { [string]: string? })[spotId] == nil and Suite.roomOpen(spot.room, data.goldKey) then
		(data.suite :: { [string]: string? })[spotId] = item.id
	end
	Analytics.custom(player, "Boutique item granted", nil, { item.id, item.kind, item.source })
end
-- (Build 116: the Fest Stall gives its pieces the same way.)
Shop.own = function(player: Player, data: any, item: Wardrobe.Item)
	own(player, data, item)
	Shop.push(player)
end

-- A credit good for any piece at its tier or below.
local function credit(data: Profiles.Data, key: string)
	data.credits[key] = (data.credits[key] or 0) + 1
end

local function useCredit(data: Profiles.Data, item: Wardrobe.Item): boolean
	local need = Wardrobe.tierFor(item.robux or 0)
	for _, tier in Wardrobe.Tiers do
		local key = "tier" .. tostring(tier)
		if tier >= need and (data.credits[key] or 0) > 0 then
			data.credits[key] -= 1
			if data.credits[key] <= 0 then
				data.credits[key] = nil
			end
			return true
		end
	end
	return false
end

local function notice(player: Player, title: string, line: string)
	shopEvent:FireClient(player, { op = "notice", title = title, line = line })
end

-- Outside a receipt (a piece paid for with credit), the same steps as a grant, applied at once.
local function direct(player: Player, data: Profiles.Data): any
	return {
		player = player,
		data = data,
		touch = function(_self: any, other: Player): Profiles.Data?
			return Profiles.get(other)
		end,
		after = function(_self: any, fn: () -> ())
			fn()
		end,
	}
end

-- Gives a piece to another guest in the house (`ctx`: a grant's context, or `direct`). If they've
-- gone (or already have it), the buyer keeps a credit instead.
local function giftTo(ctx: any, recipientId: number, item: Wardrobe.Item, key: string): boolean
	local player, data = ctx.player :: Player, ctx.data :: Profiles.Data
	local recipient = Players:GetPlayerByUserId(recipientId)
	local present = if recipient then Profiles.get(recipient) else nil
	-- (Regional pricing: a gift only goes to a guest whose price level isn't above the giver's.)
	if not recipient or not present or present.owned[item.id] or not PriceLevels.canGift(player, recipient) then
		credit(data, key)
		ctx:after(function()
			notice(player, "The Boutique", "Your gift couldn't be handed over, so it's kept as credit.")
		end)
		return false
	end
	local rdata = ctx:touch(recipient) :: Profiles.Data
	own(recipient, rdata, item)
	table.insert(rdata.gifts, { from = Names.of(player), item = item.id, at = os.time() })
	while #rdata.gifts > 20 do
		table.remove(rdata.gifts, 1)
	end
	ctx:after(function()
		shopEvent:FireClient(recipient, { op = "gift", from = Names.of(player), item = card(item, rdata) })
		Shop.handOver(recipient, Names.of(player), item.name)
		Shop.push(recipient)
		Analytics.custom(player, "Boutique gift sent", nil, { item.id })
	end)
	return true
end

-- Something a guest bought already belongs to them: it becomes Boutique credit, never lost.
local function duplicate(ctx: Grants.Context, title: string, line: string)
	credit(ctx.data, ctx.product.Rules.DuplicateCredit or "tier99")
	local player = ctx.player
	ctx:after(function()
		notice(player, title, line)
	end)
end

local function registerHandlers()
	-- A Boutique price tier: the piece the guest chose (for them, or as a gift), or credit.
	Grants.register("boutiqueTier", function(ctx: Grants.Context)
		local player, data, key = ctx.player, ctx.data, ctx.key
		local p = data.pending
		local item = if p.item ~= "" then Wardrobe.get(p.item) else nil
		if p.product == key and item and os.time() - p.at <= Config.data.Products.choiceSeconds then
			data.pending = { product = "", item = "", giftTo = 0, at = 0 }
			if p.giftTo ~= 0 then
				giftTo(ctx, p.giftTo, item, key)
			elseif data.owned[item.id] then
				credit(data, key)
			else
				own(player, data, item)
				-- (Build 110) Granted inside the receipt: the guest's screen shows the moment it became
				-- theirs, only once the grant is saved.
				local shown = card(item, data)
				ctx:after(function()
					shopEvent:FireClient(player, { op = "acquired", item = shown })
				end)
			end
		else
			-- No choice on file (it expired, or the purchase came from elsewhere): credit.
			credit(data, key)
		end
		ctx:after(function()
			Shop.push(player)
		end)
	end)

	-- The Gold Key for another guest; if they've gone (or hold it), it's the buyer's (or credit).
	Grants.register("goldKeyGift", function(ctx: Grants.Context)
		local player, data = ctx.player, ctx.data
		local p = data.pending
		local recipient = if p.product == ctx.key and p.giftTo ~= 0 then Players:GetPlayerByUserId(p.giftTo) else nil
		local present = if recipient then Profiles.get(recipient) else nil
		data.pending = { product = "", item = "", giftTo = 0, at = 0 }
		if recipient and present and not present.goldKey and PriceLevels.canGift(player, recipient) then
			local rdata = ctx:touch(recipient) :: Profiles.Data
			rdata.goldKey = true
			table.insert(rdata.gifts, { from = Names.of(player), item = "goldKey", at = os.time() })
			while #rdata.gifts > 20 do
				table.remove(rdata.gifts, 1)
			end
			ctx:after(function()
				notice(recipient, "The Gold Key", Names.of(player) .. " gave you the Gold Key.")
				Shop.handOver(recipient, Names.of(player), "the Gold Key")
				Dressing.nameplate(recipient)
				Shop.push(recipient)
				Analytics.custom(player, "Gold Key gifted", nil, nil)
			end)
		elseif not data.goldKey then
			data.goldKey = true
			ctx:after(function()
				notice(player, "The Gold Key", "Your gift couldn't be handed over, so the Gold Key is yours.")
				Dressing.nameplate(player)
			end)
		else
			credit(data, "tier499")
			ctx:after(function()
				notice(player, "The Gold Key", "Your gift couldn't be handed over, so it's kept as Boutique credit.")
			end)
		end
		ctx:after(function()
			Shop.push(player)
		end)
	end)

	-- A Gilt purse: its Gilt, at once.
	Grants.register("gilt", function(ctx: Grants.Context)
		local player, data = ctx.player, ctx.data
		-- (Build 128) Hours of the guest's own earning, if more (never less than shown to them).
		local amount = Shop.purseAmount(player, data, ctx.product.Key)
		data.gilt += amount
		-- (Bought Gilt is tallied on the guest's Fortune page, a record only: it counts on the
		-- Wealthiest boards like all Gilt. server/Fortune.)
		local d = data :: any
		if type(d.empire) ~= "table" then
			d.empire = {}
		end
		d.empire.bought = (tonumber(d.empire.bought) or 0) + amount
		ctx:after(function()
			Analytics.source(player, "Gilt", amount, data.gilt, "Purchase")
			notice(player, "Gilt", string.format("+%s Gilt. Thank you.", Gilt.format(amount)))
			Gilt.changed(player)
		end)
	end)

	Grants.register("doubleGilt", function(ctx: Grants.Context)
		if ctx.data.doubleGilt then
			duplicate(ctx, "Double Gilt", "Double Gilt was already yours, so this one is kept as Boutique credit.")
			return
		end
		ctx.data.doubleGilt = true
		local player = ctx.player
		ctx:after(function()
			notice(player, "Double Gilt", "Every Gilt you earn is doubled, for good.")
			Shop.push(player)
		end)
	end)

	-- A Golden Hour for the whole house: kept as a credit, started as soon as the receipt is
	-- acknowledged (and on the buyer's next arrival if this server stopped first).
	Grants.register("goldenHour", function(ctx: Grants.Context)
		Perks.add(ctx.data, "goldenHour", 1)
		local player = ctx.player
		ctx:after(function()
			Perks.tryAuto(player, "goldenHour")
		end)
	end)
	Perks.autoUse.goldenHour = function(player: Player, data: Profiles.Data): boolean
		if not Perks.use(player, data, "goldenHour", "goldenHour") then
			return false
		end
		Shop.goldenHour(player, ProductConfig.byKey.goldenHour.Reward.Minutes * 60)
		return true
	end

	-- The Gold Key as a developer product (the game pass is granted by Roblox's ownership check).
	Grants.register("goldKey", function(ctx: Grants.Context)
		if ctx.data.goldKey then
			duplicate(ctx, "The Gold Key", "The Gold Key was already yours, so this one is kept as Boutique credit.")
			return
		end
		ctx.data.goldKey = true
		local player = ctx.player
		ctx:after(function()
			notice(player, "The Gold Key", "The Gold Key is yours.")
			Dressing.nameplate(player)
			Shop.push(player)
		end)
	end)

	-- (Build 131) The Butler: the tip jar emptied into the guest's Gilt as it fills (server/Brainrots).
	Grants.register("butler", function(ctx: Grants.Context)
		local d = ctx.data :: any
		if d.butler == true then
			duplicate(ctx, "The Butler", "The Butler was already yours, so this one is kept as Boutique credit.")
			return
		end
		d.butler = true
		local player = ctx.player
		ctx:after(function()
			notice(player, "The Butler", "Your tip jar empties into your Gilt every minute while you play.")
			player:SetAttribute("Butler", true)
			Shop.push(player)
		end)
	end)

	Grants.register("introduction", function(ctx: Grants.Context)
		if ctx.data.introduction then
			duplicate(ctx, "The Introduction", "The Introduction was already yours, so this one is kept as Boutique credit.")
			return
		end
		ctx.data.introduction = true
		for _, item in introductionItems() do
			own(ctx.player, ctx.data, item)
		end
		local player = ctx.player
		ctx:after(function()
			Shop.push(player)
		end)
	end)

	-- A salute: kept as a credit and played as soon as the receipt is acknowledged.
	Grants.register("salute", function(ctx: Grants.Context)
		local key = "salute_" .. tostring(ctx.product.Reward.Salute)
		Perks.add(ctx.data, key, 1)
		local player = ctx.player
		ctx:after(function()
			Perks.tryAuto(player, key)
		end)
	end)
	for _, salute in Salutes.List do
		local key = "salute_" .. salute.id
		Perks.autoUse[key] = function(player: Player, data: Profiles.Data): boolean
			if not Perks.use(player, data, key, key) then
				return false
			end
			SaluteService.play(player, salute.id)
			return true
		end
	end

	Grants.register("ledger", function(ctx: Grants.Context)
		if LedgerService.view(ctx.data).leather then
			duplicate(ctx, "The Ledger", "This Term's Leather-Bound Ledger was already yours, so this one is kept as Boutique credit.")
			return
		end
		LedgerService.bindLeather(ctx.player, ctx.data, true)
		local player = ctx.player
		ctx:after(function()
			LedgerService.changed(player, nil)
		end)
	end)

	Grants.register("season", function(ctx: Grants.Context)
		local granted = 0
		for _, item in Wardrobe.seasonPieces(Season.current().id) do
			if Wardrobe.deliverable(item) and not ctx.data.owned[item.id] then
				own(ctx.player, ctx.data, item)
				granted += 1
			end
		end
		if granted == 0 then
			duplicate(ctx, "The Season Collection", "The season's pieces were already yours, so this one is kept as Boutique credit.")
		end
		local player = ctx.player
		ctx:after(function()
			Shop.push(player)
		end)
	end)
end

-- Who may be shown each Boutique product's purchase window (checked on the server whenever one
-- is asked for, whatever asked).
local function registerEligibility()
	Store.eligibility.doubleGilt = function(_player: Player, data: Profiles.Data): (boolean, string?)
		return not data.doubleGilt, "Double Gilt is yours."
	end
	local function goldKey(_player: Player, data: Profiles.Data): (boolean, string?)
		return not data.goldKey, "The Gold Key is yours."
	end
	Store.eligibility.goldKey = goldKey
	Store.eligibility.goldKeyProduct = goldKey
	Store.eligibility.goldKeyGift = function(player: Player, data: Profiles.Data): (boolean, string?)
		local p = data.pending
		local recipient = if p.product == "goldKeyGift" and p.giftTo ~= 0 then Players:GetPlayerByUserId(p.giftTo) else nil
		local rdata = if recipient then Profiles.get(recipient) else nil
		if not recipient or recipient == player or not rdata then
			return false, "That guest isn't in the house just now."
		elseif rdata.goldKey then
			return false, Names.of(recipient) .. " already holds the Gold Key."
		end
		return PriceLevels.canGift(player, recipient, true)
	end
	Store.eligibility.introduction = function(_player: Player, data: Profiles.Data): (boolean, string?)
		if data.introduction or not inFirstWeek(data) or not introductionReady() then
			return false, "The Introduction is only offered in a guest's first week."
		end
		return true, nil
	end
	Store.eligibility.ledger = function(_player: Player, data: Profiles.Data): (boolean, string?)
		local view = LedgerService.view(data)
		if view.card then
			return false, "The Leather-Bound Ledger comes with your Black Card."
		elseif view.leather then
			return false, "This Term's Leather-Bound Ledger is yours."
		end
		return true, nil
	end
	Store.eligibility.season = function(_player: Player, data: Profiles.Data): (boolean, string?)
		for _, item in Wardrobe.seasonPieces(Season.current().id) do
			if Wardrobe.deliverable(item) and not data.owned[item.id] then
				return true, nil
			end
		end
		return false, "The season's pieces are already yours."
	end
	for _, salute in Salutes.List do
		Store.eligibility["salute_" .. salute.id] = function(_player: Player, _data: Profiles.Data): (boolean, string?)
			local open = Workspace:GetAttribute("HolidayGame")
			if not Salutes.offered(salute, if type(open) == "string" then open else nil) then
				return false, salute.name .. " comes with its holiday."
			end
			if SaluteService.full() then
				return false, "A few salutes are already waiting their turn. Try again in a minute."
			end
			return true, nil
		end
	end
end

---------------------------------------------------------------------------------------------------
-- Requests from the Boutique
---------------------------------------------------------------------------------------------------
-- Asks the server's Store to show a purchase window, and says how it went.
local function prompt(player: Player, key: string, context: string): { [string]: any }
	local ok, why = Store.prompt(player, key, context)
	return { ok = ok, why = why, prompted = ok }
end

local function buy(player: Player, data: Profiles.Data, itemId: string, recipientId: number?): { [string]: any }
	local item = Wardrobe.get(itemId)
	if not item or not item.robux then
		return { ok = false, why = "That isn't sold here." }
	end
	if not Boutique.onSale(item.id, Season.current().id) or not Wardrobe.deliverable(item) then
		return { ok = false, why = "That piece isn't on the shelves today." }
	end
	local key = tierKey(item) :: string
	if recipientId then
		local recipient = Players:GetPlayerByUserId(recipientId)
		local rdata = recipient and Profiles.get(recipient)
		if not recipient or recipient == player or not rdata then
			return { ok = false, why = "That guest isn't in the house just now." }
		elseif rdata.owned[item.id] then
			return { ok = false, why = "They already have it." }
		end
		local allowed, why = PriceLevels.canGift(player, recipient, true)
		if not allowed then
			return { ok = false, why = why }
		end
	elseif data.owned[item.id] then
		return { ok = false, why = "It's already yours." }
	end
	-- Credit from an earlier purchase pays for it at once.
	if useCredit(data, item) then
		if recipientId then
			giftTo(direct(player, data), recipientId, item, key)
		else
			own(player, data, item)
		end
		Shop.push(player)
		return { ok = true, credited = true }
	end
	if not Catalog.enabled(key) then
		return { ok = false, why = "The Boutique isn't open for purchases yet." }
	end
	data.pending = { product = key, item = item.id, giftTo = recipientId or 0, at = os.time() }
	return prompt(player, key, if recipientId then "gift" else "shelf")
end

local function buyWithGilt(player: Player, data: Profiles.Data, itemId: string): { [string]: any }
	local item = Wardrobe.get(itemId)
	if not item or Wardrobe.retired(item) then
		return { ok = false, why = "That isn't sold for Gilt." }
	end
	-- The house's own pieces have a Gilt price; a Boutique piece can be had for Gilt on the days
	-- it's on the shelves.
	local cost: number? = if item.source == "gilt" or item.source == "standing" then giltPrice(item) else nil
	if item.source == "boutique" then
		if not Boutique.onSale(item.id, Season.current().id) then
			return { ok = false, why = "That piece isn't on the shelves today." }
		end
		cost = giltAlt(item)
	end
	if not cost then
		return { ok = false, why = "That isn't sold for Gilt." }
	end
	local price = cost :: number
	if data.owned[item.id] then
		return { ok = false, why = "It's already yours." }
	end
	if not Wardrobe.deliverable(item) then
		return { ok = false, why = "That piece isn't ready yet." }
	end
	if item.standing and not Standing.atLeast(data.nights.count, data.stats.rounds, item.standing) then
		return { ok = false, why = "That piece is for " .. item.standing .. "s of the house." }
	end
	if data.gilt < price then
		return { ok = false, short = "Gilt", why = string.format("Insufficient Gilt: %s more.", Gilt.format(price - data.gilt)) }
	end
	data.gilt -= price
	own(player, data, item)
	Analytics.sink(player, "Gilt", price, data.gilt, item.id)
	Shop.push(player)
	return { ok = true }
end

local onAsk: (player: Player, request: unknown) -> any
onAsk = function(player: Player, request: unknown): any
	-- (Rate-limited and type-checked by RemoteGuard before it gets here; every field is still
	-- checked below before it's used.)
	if RemoteGuard.message(request, 12, 1) == nil then
		return nil
	end
	local data = Profiles.get(player)
	if not data then
		return { ok = false, why = "Your ledger is still being opened." }
	end
	local r = request :: { [string]: unknown }
	local op = r.op
	if op == "shelves" then
		return shelves(player, data)
	elseif op == "buy" and type(r.item) == "string" then
		local recipient = if type(r.giftTo) == "number" then r.giftTo :: number else nil
		return buy(player, data, r.item :: string, recipient)
	elseif op == "buyGilt" and type(r.item) == "string" then
		return buyWithGilt(player, data, r.item :: string)
	elseif op == "booster" and type(r.id) == "string" and #(r.id :: string) <= 24 then
		local result = require(script.Parent.Boosters).buy(player, data, r.id :: string)
		if result.ok then
			Shop.push(player)
		end
		return result
	elseif op == "market" and type(r.id) == "string" and #(r.id :: string) <= 40 then
		return buyMarket(player, data, r.id :: string)
	elseif op == "seen" then
		-- (The Boutique was opened: today's shelves are seen, and its key's New mark goes.)
		(data :: any).boutiqueSeen = Boutique.day()
		player:SetAttribute("BoutiqueNew", nil)
		return { ok = true }
	elseif op == "equip" and r.kind == "suite" then
		return { ok = false, why = "Suite pieces are placed from the bell in your Suite." }
	elseif op == "equip" and type(r.kind) == "string" and type(r.id) == "string" then
		-- (Build 127) `slot`: take off just that piece of an outfit ("look" with an empty id).
		local slot = if type(r.slot) == "string" and Wardrobe.SlotNames[r.slot :: string] then r.slot :: string else nil
		local ok = Dressing.equip(player, r.kind :: string, r.id :: string, slot)
		Shop.push(player)
		return { ok = ok, outfit = Dressing.outfit(data), equipped = data.equipped }
	elseif op == "goldKey" then
		if data.goldKey then
			return { ok = false, why = "The Gold Key is yours." }
		end
		local sell = Store.sellable("goldKey")
		if not sell then
			return { ok = false, why = "The Gold Key isn't on sale yet." }
		end
		return prompt(player, sell, "goldKey")
	elseif op == "offer" and type(r.key) == "string" then
		local ok, why = Store.promptOffer(player, r.key :: string, "offers")
		return { ok = ok, why = why, prompted = ok }
	elseif op == "offers" then
		local offers = Shop.offers(player, data)
		local keys = {}
		for _, o in offers do
			table.insert(keys, o.key)
		end
		Store.impressions(player, keys)
		return { offers = offers, doubleGilt = data.doubleGilt, gilt = data.gilt }
	elseif op == "goldKeyGift" and type(r.userId) == "number" then
		local recipient = Players:GetPlayerByUserId(r.userId :: number)
		local rdata = recipient and Profiles.get(recipient)
		if not Catalog.enabled("goldKeyGift") then
			return { ok = false, why = "Giving the Gold Key isn't offered yet." }
		elseif not recipient or recipient == player or not rdata then
			return { ok = false, why = "That guest isn't in the house just now." }
		elseif rdata.goldKey then
			return { ok = false, why = Names.of(recipient) .. " already holds the Gold Key." }
		end
		local allowed, why = PriceLevels.canGift(player, recipient, true)
		if not allowed then
			return { ok = false, why = why }
		end
		data.pending = { product = "goldKeyGift", item = "", giftTo = recipient.UserId, at = os.time() }
		return prompt(player, "goldKeyGift", "gift")
	elseif op == "ledgerLeather" then
		return prompt(player, "ledger", "ledger")
	elseif op == "introduction" then
		local ok, why = Store.eligibility.introduction(player, data)
		if not ok then
			return { ok = false, why = why }
		end
		return prompt(player, "introduction", "introduction")
	elseif op == "season" then
		return prompt(player, "season", "season")
	elseif op == "ledger" then
		return LedgerService.view(data)
	elseif op == "register" then
		return Shop.register(data)
	elseif op == "salutePreview" and type(r.id) == "string" then
		-- Studio only (a live server is never Studio): the owner sees a salute before its
		-- developer product exists. Nothing is bought or granted; it only plays.
		local id = r.id :: string
		if not studio() or not Salutes.byId[id] then
			return { ok = false, why = "Previews are only in Studio." }
		end
		if SaluteService.full() then
			return { ok = false, why = "A few salutes are already waiting their turn. Try again in a minute." }
		end
		SaluteService.play(player, id)
		return { ok = true, notice = { title = "Preview", line = "Playing in Studio, free. Create the developer product \"Salute: " .. Salutes.byId[id].product .. "\" to sell it." } }
	elseif op == "studioReset" then
		-- Studio only: forget this tester's Gold Key, so its purchase can be tried again.
		if not studio() then
			return { ok = false, why = "Only in Studio." }
		end
		data.goldKey = false
		Dressing.nameplate(player)
		task.defer(Shop.push, player)
		return { ok = true, notice = { title = "Studio", line = "Your test Gold Key is gone: buy it again to see the purchase." } }
	elseif op == "salute" and type(r.id) == "string" then
		if not Salutes.byId[r.id :: string] or not Catalog.enabled("salute_" .. (r.id :: string)) then
			return { ok = false, why = "That salute isn't offered yet." }
		end
		return prompt(player, "salute_" .. (r.id :: string), "salute")
	elseif op == "notify" and (r.answer == "granted" or r.answer == "declined") then
		Analytics.custom(player, if r.answer == "granted" then "Notification opt-in granted" else "Notification opt-in declined", nil, nil)
		return { ok = true }
	elseif op == "admire" and type(r.userId) == "number" then
		return Social.admire(player, r.userId :: number)
	elseif op == "guestBook" then
		return Social.guestBook(player, data)
	elseif op == "sign" and type(r.line) == "number" then
		return Social.sign(player, data, r.line :: number)
	elseif op == "circle" then
		return CircleService.view(player, data)
	elseif op == "circleFound" then
		local result = CircleService.found(player, data, r.choice)
		Shop.push(player)
		return result
	elseif op == "circleInvite" and type(r.userId) == "number" then
		return CircleService.invite(player, data, r.userId :: number)
	elseif op == "circleRequest" and type(r.userId) == "number" then
		return CircleService.request(player, data, r.userId :: number)
	elseif op == "circleAnswer" and type(r.kind) == "string" and type(r.circle) == "string" and type(r.from) == "number" then
		return CircleService.answer(player, data, r.kind :: string, r.circle :: string, r.from :: number, r.yes == true)
	elseif op == "circleLeave" then
		return CircleService.leave(player, data)
	elseif op == "suite" then
		return Shop.suite(data)
	elseif op == "buyPool" and type(r.how) == "string" and #(r.how :: string) <= 8 then
		return Shop.buyPool(player, data, r.how :: string)
	elseif op == "place" and type(r.spot) == "string" and type(r.id) == "string" then
		return Shop.place(player, data, r.spot :: string, r.id :: string)
	elseif op == "blackCard" then
		return { offered = BlackCard.offered(), held = data.blackCard.active, price = BlackCard.price(), look = (Wardrobe.cardholderLook() or {} :: any).name }
	elseif op == "holdCard" then
		if data.blackCard.active then
			return { ok = false, why = "You hold the Black Card." }
		elseif not BlackCard.offered() then
			return { ok = false, why = "The Black Card isn't offered yet." }
		end
		return { ok = BlackCard.offer(player), prompted = true }
	elseif op == "fests" then
		-- (Build 116) The Fest Stall: what the season's currency buys, and the guest's balance.
		return FestService.stall(data)
	elseif op == "buyFests" and type(r.id) == "string" and #(r.id :: string) <= 48 then
		return FestService.buy(player, data, r.id :: string)
	elseif op == "wardrobe" then
		local out = {}
		for _, kind in Wardrobe.Kinds do
			local pieces = {}
			for id in data.owned do
				local item = Dressing.item(id)
				if item and item.kind == kind then
					table.insert(pieces, card(item, data))
				end
			end
			for _, item in Wardrobe.all do
				if item.kind == kind and not data.owned[item.id] and ((item.source == "goldKey" and data.goldKey) or ((item.source == "blackCard" or item.source == "rank" or item.source == "tour" or item.source == "level") and Dressing.canWear(data, item))) then
					table.insert(pieces, card(item, data))
				end
			end
			table.sort(pieces, function(a, b)
				return a.name < b.name
			end)
			out[kind] = pieces
		end
		-- (Build 119) Every wealth rank's piece, had or still to reach.
		local ranks = {}
		for _, item in Wardrobe.rankPieces() do
			local rk = GiltScale.Ranks[item.rank or 1]
			table.insert(ranks, { id = item.id, name = item.name, kind = item.kind, rank = item.rank, rankName = rk and rk.name or "", owned = Dressing.canWear(data, item), style = item.style })
		end
		-- (Build 124) Every outfit, aura and trail still to find, with how each is had (the
		-- wealth ranks' have their own row; a season's only in its season; nothing that can't be
		-- delivered yet, and no one-off welcome offer).
		local find = {}
		local season = Seasons.now().id
		for _, kind in Wardrobe.Wearable do
			local still = {}
			for _, item in Wardrobe.all do
				if item.kind == kind and not data.owned[item.id] and item.source ~= "rank" and item.source ~= "introduction" and not Wardrobe.retired(item) and (item.source ~= "season" or item.season == season) and Wardrobe.deliverable(item) and not Dressing.canWear(data, item) then
					table.insert(still, item)
				end
			end
			table.sort(still, Wardrobe.findOrder)
			local shown = {}
			for _, item in still do
				table.insert(shown, { id = item.id, name = item.name, kind = item.kind, rarity = item.rarity, how = Wardrobe.howToGet(item), style = item.style })
			end
			find[kind] = shown
		end
		return { kinds = out, equipped = data.equipped, outfit = Dressing.outfit(data), names = Wardrobe.KindNames, ranks = ranks, find = find }
	end
	return nil
end

-- The Suite, spot by spot: what's there and what the guest could put there.
function Shop.suite(data: Profiles.Data): { [string]: any }
	local spots = {}
	for _, spot in Suite.Spots do
		local options = {}
		for _, item in Suite.piecesFor(spot.id) do
			local mine = Dressing.canWear(data, item)
			table.insert(options, {
				id = item.id,
				name = item.name,
				line = item.line,
				owned = mine,
				source = item.source,
				gilt = giltPrice(item),
				robux = item.robux,
				standing = item.standing,
				standingOk = item.standing == nil or Standing.atLeast(data.nights.count, data.stats.rounds, item.standing),
				-- Robux pieces are sold from the Boutique's shelves on the days they're out (for
				-- Robux once its price tier's product exists, and always for Gilt).
				onSale = item.robux ~= nil and Boutique.onSale(item.id, Season.current().id) and Wardrobe.deliverable(item),
				robuxOnSale = item.robux ~= nil and Catalog.enabled("tier" .. tostring(Wardrobe.tierFor(item.robux))),
				giltAlt = giltAlt(item),
				-- (Build 92) How a piece that isn't sold is had, said on its row.
				how = if item.source == "trophy" then (Trophies.byItem[item.id] and Trophies.byItem[item.id].how)
					elseif item.source == "prestige" then "With a laurel of Maison Prestige"
					elseif item.source == "island" then "For pearls, at the Pearl Exchange on Luxury Island"
					else nil,
			})
		end
		table.insert(spots, {
			id = spot.id,
			name = spot.name,
			room = spot.room,
			open = Suite.roomOpen(spot.room, data.goldKey),
			house = spot.house,
			placed = data.suite[spot.id] or "",
			options = options,
		})
	end
	local P = Suite.Pool
	return {
		spots = spots,
		rooms = Suite.RoomNames,
		gilt = data.gilt,
		goldKey = data.goldKey,
		-- (Build 105) The Infinity Pool: its prices, and whether it's theirs.
		pool = { owned = data.flags.infinityPool == true, gilt = P.gilt, gems = P.gems, name = P.name, line = P.line, heldGems = data.gems },
	}
end

-- (Build 105) Buys the Infinity Pool for a guest's own Suite, once, at the price shown: all of it
-- in Gilt or all of it in Gems (`how`), or nothing at all. Kept for good.
function Shop.buyPool(player: Player, data: Profiles.Data, how: string): { [string]: any }
	local P = Suite.Pool
	if data.flags.infinityPool == true then
		return { ok = false, why = "The Infinity Pool is already yours." }
	end
	if how == "gilt" then
		if data.gilt < P.gilt then
			return { ok = false, short = "Gilt", why = string.format("Insufficient Gilt: %s more.", Gilt.format(P.gilt - data.gilt)) }
		end
		data.gilt -= P.gilt
		Analytics.sink(player, "Gilt", P.gilt, data.gilt, "infinityPool")
		Gilt.changed(player)
	elseif how == "gems" then
		if data.gems < P.gems then
			return { ok = false, short = "Gems", why = string.format("Not enough Gems yet: %d more.", P.gems - data.gems) }
		end
		data.gems -= P.gems
		player:SetAttribute("Gems", data.gems)
		Analytics.sink(player, "Gems", P.gems, data.gems, "infinityPool")
	else
		return { ok = false, why = "Gilt or Gems." }
	end
	data.flags.infinityPool = true
	player:SetAttribute("SuitePool", true)
	pcall(Shop.poolChanged, player)
	Shop.push(player)
	return { ok = true }
end

-- Puts a piece in a spot of the guest's Suite ("" takes it away).
-- (Build 92) A House Trophy just earned: said to the guest, and their Suite's list shows it theirs.
function Shop.trophy(player: Player, t: Trophies.Trophy)
	local item = Wardrobe.get(t.item)
	local name = if item then item.name else "A trophy"
	shopEvent:FireClient(player, {
		op = "notice",
		title = "A trophy for your Suite",
		line = string.format("%s, from %s. Ring the bell in your Suite to place it.", name, t.game),
	})
	Shop.push(player)
end

function Shop.place(player: Player, data: Profiles.Data, spotId: string, id: string): { [string]: any }
	local item = if id ~= "" then Wardrobe.get(id) else nil
	if id ~= "" and not item then
		return { ok = false, why = "That piece isn't known." }
	end
	local ok, why = Suite.canPlace(spotId, item, item ~= nil and Dressing.canWear(data, item), data.goldKey)
	if not ok then
		return { ok = false, why = why }
	end
	-- (An empty spot shows the house's own piece, or nothing.)
	(data.suite :: { [string]: string? })[spotId] = if id ~= "" then id else nil
	Shop.push(player)
	return { ok = true }
end

local function syncGoldKey(player: Player)
	local id = Catalog.idOf("goldKey")
	local data = Profiles.get(player)
	if id == 0 or not data then
		return
	end
	local ok, owns = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, id)
	end)
	if ok and owns and not data.goldKey then
		data.goldKey = true
		Dressing.nameplate(player)
		Shop.push(player)
	end
end

-- Opens a panel on a guest's screen ("boutique", "wardrobe" or "ledger").
-- (Build 105) The panel prompts wired so far (Shop.start): for tests.
local wired: { [ProximityPrompt]: boolean } = {}
function Shop.wiredPrompts(): number
	local n = 0
	for _ in wired do
		n += 1
	end
	return n
end

function Shop.open(player: Player, panel: string)
	shopEvent:FireClient(player, { op = "open", panel = panel })
end

-- The dress form wears the week's first featured piece; its plate names both.
local function dressTheForm()
	local featured = Boutique.featured()
	local maison = workspace:FindFirstChild("Maison")
	local room = maison and maison:FindFirstChild("Boutique")
	if not room then
		return
	end
	local first = featured[1]
	for _, d in room:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("DressForm") and first then
			local colour = first.style.felt or first.style.colour or first.style.back or first.style.frame
			if typeof(colour) == "Color3" then
				d.Color = colour
			end
		elseif d:IsA("BasePart") and d:GetAttribute("FeaturedPlate") then
			local gui = d:FindFirstChildOfClass("SurfaceGui")
			local labels = {}
			if gui then
				for _, l in gui:GetDescendants() do
					if l:IsA("TextLabel") then
						table.insert(labels, l)
					end
				end
			end
			if labels[2] and #featured > 0 then
				local names = {}
				for _, item in featured do
					table.insert(names, item.name)
				end
				labels[2].Text = table.concat(names, " · ")
			end
		end
	end
end

function Shop.start()
	registerHandlers()
	registerEligibility()
	local CollectionService = game:GetService("CollectionService")
	local panels: { [string]: string } = { BoutiqueCounter = "boutique", WardrobeMirror = "wardrobe", LedgerBook = "ledger", RegisterBook = "register", BlackCardLectern = "blackCard", SuiteFurnish = "suite", CircleBook = "circles", SaluteDesk = "salutes", GuestBook = "guestBook", VaultLedger = "showcase" }
	-- (Build 105) Wired as each one comes into the world, not only those standing at start: every
	-- guest's private wing is a copy of the Suite and the Vault made when they arrive, and until
	-- now its Register, Arrange, Furnish and Wardrobe prompts were never connected (they did
	-- nothing when pressed).
	local function wire(part: Instance, panel: string)
		local p = part:FindFirstChildOfClass("ProximityPrompt")
		if not p or wired[p] then
			return
		end
		wired[p] = true
		p.Triggered:Connect(function(player: Player)
			Shop.open(player, panel)
		end)
		pcall(function()
			p.Destroying:Connect(function()
				wired[p] = nil
			end)
		end)
	end
	for tag, panel in panels do
		for _, part in CollectionService:GetTagged(tag) do
			wire(part, panel)
		end
		CollectionService:GetInstanceAddedSignal(tag):Connect(function(part: Instance)
			-- (Deferred: a part tagged before its prompt is put on it still finds it.)
			task.defer(wire, part, panel)
		end)
	end

	task.spawn(function()
		while true do
			dressTheForm()
			task.wait(600)
		end
	end)
	RemoteGuard.invoke(Remotes.func("ShopAsk"), "shopAsk", onAsk)
	-- The Gold Key pass bought here: confirmed with Roblox (UserOwnsGamePassAsync) before it's
	-- given, since the "purchase finished" event only says a window closed. (In Studio, where a
	-- pass "bought" is a free test purchase Roblox never records as owned, the event is enough.)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, passId: number, purchased: boolean)
		if not purchased or passId ~= Catalog.idOf("goldKey") then
			return
		end
		task.spawn(function()
			for attempt = 1, ProductConfig.Settings.PassConfirmTries do
				local data = Profiles.get(player)
				if not data or player.Parent ~= Players or data.goldKey then
					return
				end
				local ok, owns = pcall(function()
					return game:GetService("RunService"):IsStudio() or MarketplaceService:UserOwnsGamePassAsync(player.UserId, passId)
				end)
				if ok and owns then
					data.goldKey = true
					Analytics.custom(player, "Gold Key bought", nil, nil)
					Dressing.nameplate(player)
					Shop.push(player)
					return
				end
				task.wait(attempt * 2)
			end
		end)
	end)
	BlackCard.changed = function(player: Player, notice: string?)
		local data = Profiles.get(player)
		if data then
			LedgerService.claim(player, data)
		end
		Dressing.nameplate(player)
		Shop.push(player)
		if notice then
			shopEvent:FireClient(player, { op = "notice", title = "The Black Card", line = notice })
		end
	end
	BlackCard.start()
	-- (Build 96) The Boutique key's New mark: the day's shelves (and the Brainrot Market) turned
	-- since the guest last opened it. A real change, once a day; never a timer.
	local function markNew(player: Player, data: Profiles.Data)
		player:SetAttribute("BoutiqueNew", if (data :: any).boutiqueSeen ~= Boutique.day() then true else nil)
	end
	Profiles.Loaded:Connect(function(player: Player, data: Profiles.Data)
		LedgerService.claim(player, data)
		task.spawn(syncGoldKey, player)
		Shop.push(player)
		markNew(player, data)
	end)
	task.spawn(function()
		local last = Boutique.day()
		while true do
			task.wait(30)
			if Boutique.day() ~= last then
				last = Boutique.day()
				for _, p in Players:GetPlayers() do
					local data = Profiles.get(p)
					if data then
						markNew(p, data)
					end
				end
			end
		end
	end)
	LedgerService.changed = function(player: Player, pages: { number }?)
		if pages then
			shopEvent:FireClient(player, { op = "pages", pages = pages })
		end
		Shop.push(player)
	end
	Gilt.changed = function(player: Player)
		Shop.push(player)
	end
end

return Shop
