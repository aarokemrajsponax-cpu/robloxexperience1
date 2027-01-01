--!strict
-- What's sold for Robux (Shared/Products says what, and at which product number): two weapons, three
-- powers, Extra Time, Hatch Now, a Cocoon Storm, Luck Boosters, things to wear, and the Starter Pack. Never money, and never cocoons.
--
-- A purchase becomes a thing in one place, here, from the receipt Roblox's servers hand to ours. It's
-- safe to be handed the same receipt any number of times: its number is kept in the player's save, in
-- the same write as the thing itself, and Roblox is only told "done" once that save has landed.

local MarketplaceService = game:GetService("MarketplaceService")
local PolicyService = game:GetService("PolicyService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Products = require(ReplicatedStorage.Shared.Products)
local Seasons = require(ReplicatedStorage.Shared.Seasons)
local Steady = require(ReplicatedStorage.Shared.Steady)
local Storm = require(ReplicatedStorage.Shared.Storm)
local Guard = require(script.Parent.Parent.Guard)
local Bases = require(script.Parent.Bases)
local Data = require(script.Parent.Data)
local Risk = require(script.Parent.Risk)
local RoundService = require(script.Parent.RoundService)

local Shop = {}
Shop.WAIT = 20 -- seconds for a save to open, or to land

local DONE, LATER = Enum.ProductPurchaseDecision.PurchaseGranted, Enum.ProductPurchaseDecision.NotProcessedYet

-- The style the season on now has for sale.
local function season(): string
	return Seasons.running(Workspace:GetServerTimeNow()).season.extra
end

-- What an item is for this player: its name in Config. The season's is the one they were shown the
-- price of, even if the season has turned (or they've left and come back) since.
local function thing(item: Products.Item, save: Data.Save): string?
	if item.kind == "season" then
		local wanted = Config.Styles[save.wanted]
		return if wanted and not save.styles[save.wanted] then save.wanted else season()
	end
	return item.gives
end

local function owned(item: Products.Item, save: Data.Save, name: string?): boolean
	if item.kind == "time" then
		return save.extra + (item.count or 1) > Config.Extra.most
	elseif item.kind == "hatch" then
		-- (Nothing with a wait worth paying for, or one paid for already.)
		return save.rush > 0 or Economy.longest(save.hatching, Workspace:GetServerTimeNow()) < Config.Rush.least
	elseif item.kind == "luck" then
		return (save.luck[item.id] or 0) >= Config.Luck.hold
	elseif item.kind == "storm" then
		local now = Workspace:GetServerTimeNow()
		return (Storm.ends(now) or now) - now > Config.Storm.most
	elseif item.kind == "auto" then
		return save.auto
	elseif item.kind == "pack" then
		return save.pack
	elseif not name then
		return true
	end
	local kept: { [string]: boolean } = if item.kind == "weapon" then save.weapons elseif item.kind == "ability" then save.abilities else save.styles
	return kept[name] == true
end

-- Bought once, and kept for good? (The rest get used up.)
local function lasts(item: Products.Item): boolean
	return item.kind ~= "time" and item.kind ~= "hatch" and item.kind ~= "storm" and item.kind ~= "luck"
end
-- Why there's no need to buy it just now.
local function already(item: Products.Item, save: Data.Save): string
	if item.kind == "time" or item.kind == "luck" then
		return "You've got as many of those as you can hold"
	elseif item.kind == "storm" then
		return "There's lots of storm left already"
	elseif item.kind == "hatch" then
		return if save.rush > 0 then "You've got one of those to use already" elseif #save.hatching == 0 then "Nothing is waiting to hatch" else "It's nearly ready anyway"
	end
	return "You've got that already"
end

local asked: { [Player]: number } = {}
local paying: { [Player]: { [number]: number } } = {} -- by product number: paid for, its receipt still to come
Shop.onPressed = function(_player: Player, _item: Products.Item) end -- (set by Services/Track) Roblox's window is opening for them
Shop.onBought = function(_player: Player, _item: Products.Item) end -- (and this) it's paid for, and theirs
Shop.HOLD = 60 -- seconds before something just paid for can be asked for again, if its receipt is slow

-- They'd like to buy something: Roblox's own window opens, if it's all right.
function Shop.buy(player: Player, about: unknown)
	local id = Guard.name(about)
	local item = if id then Products.byId[id] else nil
	local save = Bases.saveOf(player)
	if not item or not save then
		return
	end
	if item.product <= 0 then
		-- (Not on sale: for nobody, and never for nothing.)
		Bases.show(player, "no", { why = "That isn't on sale yet" })
		return
	elseif (item.kind == "hatch" or item.kind == "storm" or item.kind == "luck") and player:GetAttribute("Rush") ~= true then
		Bases.show(player, "no", { why = "Roblox doesn't sell that where you are" })
		return
	end
	-- (On a pretend save too: what's bought is theirs, and it's kept in their own. So nothing they have there is
	-- sold to them again.)
	local name = if item.kind == "season" then season() else item.gives
	local kept = Data.kept(player) or save
	local why = if owned(item, save, name) then already(item, save) elseif kept ~= save and lasts(item) and owned(item, kept, name) then "You've got that already, in your real save" else nil
	if why then
		Bases.show(player, "no", { why = why })
		return
	end
	local now = os.clock()
	if now - (asked[player] or -10) < 2 then
		return
	end
	asked[player] = now
	local paid = paying[player]
	if item.kind ~= "time" and paid and now - (paid[item.product] or -math.huge) < Shop.HOLD then
		-- (Asked again before the receipt came: they'd be paying twice for one thing.)
		Bases.show(player, "no", { why = "It's on its way. One moment" })
		return
	end
	if Risk.of(player) >= 2 then
		Bases.show(player, "paused")
		return
	end
	if item.kind == "season" and name then
		save.wanted, kept.wanted = name, name
	end
	Steady.run("Counting", Shop.onPressed, player, item) -- (never in the way of buying)
	task.spawn(function()
		local ok = pcall(function()
			MarketplaceService:PromptProductPurchase(player, item.product)
		end)
		if not ok then
			-- (Nobody has paid anything.)
			asked[player] = nil
			Bases.show(player, "no", { why = "Roblox's window didn't open. Try again" })
		end
	end)
end

-- A pet is a surprise, and a few countries don't let anybody pay towards one. Roblox knows which: there
-- (or if it can't say) Hatch Now isn't offered, and nor is a Cocoon Storm or a Luck Booster.
local function allowed(player: Player)
	local ok, policy = pcall(function()
		return (PolicyService :: any):GetPolicyInfoForPlayerAsync(player)
	end)
	player:SetAttribute("Rush", if ok and type(policy) == "table" and policy.ArePaidRandomItemsRestricted == false then true else nil)
end

-- A Hatch Now they've paid for already, used.
function Shop.rush(player: Player)
	if not Bases.hurry(player) then
		Bases.show(player, "no", { why = "Nothing is waiting to hatch" })
	end
end

-- A Luck Booster they've paid for, used on the cocoon in one of their nests. Their screen says which booster and which
-- nest, and no more than that: what it does is worked out here, and if nothing opens nothing's used.
function Shop.luck(player: Player, about: unknown)
	local id = if type(about) == "table" then Guard.name((about :: any).id) else nil
	local nest = if type(about) == "table" then Guard.number((about :: any).nest, 1, Config.Economy.nests) else nil
	local item = if id then Products.byId[id] else nil
	local save = Bases.saveOf(player)
	if not save or not item or item.kind ~= "luck" or not nest then
		return
	elseif (save.luck[item.id] or 0) < 1 then
		Bases.show(player, "no", { why = "You haven't got one of those" })
	elseif player:GetAttribute("Rush") ~= true then
		-- (Bought somewhere else. It's theirs, and it waits for them.)
		Bases.show(player, "no", { why = "Roblox doesn't allow that where you are. It's kept for you" })
	elseif not Bases.lucky(player, nest, item) then
		Bases.show(player, "no", { why = "That cocoon can't be opened just now. Your booster's kept" })
	end
end

-- An Extra Time, used: only spent if it worked.
function Shop.extra(player: Player)
	local save = Bases.saveOf(player)
	if not save or save.extra <= 0 then
		return
	end
	local no = RoundService.extend(player, os.clock())
	if no then
		Bases.show(player, "no", { why = no })
		return
	end
	save.extra -= 1
	Bases.touch(player)
end

local function saveFor(player: Player): Data.Save?
	local waited = 0
	while waited < Shop.WAIT and Players:GetPlayerByUserId(player.UserId) == player do
		local save = Bases.saveOf(player)
		if save then
			return save
		end
		task.wait(0.25)
		waited += 0.25
	end
	return nil
end

function Shop.receipt(info: any): Enum.ProductPurchaseDecision
	if type(info) ~= "table" or type(info.PlayerId) ~= "number" or type(info.ProductId) ~= "number" or info.PurchaseId == nil then
		return LATER
	end
	local id = tostring(info.PurchaseId)
	local item = Products.of(info.ProductId)
	local player = Players:GetPlayerByUserId(info.PlayerId)
	if not item then
		warn("[Shop] Somebody bought product " .. info.ProductId .. ", which isn't in Shared/Products. Roblox will offer the receipt again.")
		return LATER
	elseif not player or id == "" or #id > 100 then
		return LATER
	end
	local save = saveFor(player)
	if not save then
		return LATER
	end
	-- (Whatever save they're playing on, it goes in their own, and so does its number: that's what's written down.)
	local kept = Data.kept(player)
	if not kept then
		return LATER
	end
	if not table.find(kept.receipts, id) then
		local name = thing(item, kept)
		if lasts(item) and owned(item, kept, name) then
			-- (Shouldn't happen: the button's gone once it's theirs. The owner can put it right.)
			warn("[Shop] " .. player.Name .. " paid twice for " .. tostring(name) .. " (" .. id .. ").")
		end
		table.insert(kept.receipts, id)
		while #kept.receipts > 60 do
			table.remove(kept.receipts, 1)
		end
		if item.kind == "season" then
			save.wanted, kept.wanted = "", ""
		end
		if kept ~= save then
			Bases.keep(kept, item, name)
		end
		Bases.grant(player, item, name)
		Steady.run("Counting", Shop.onBought, player, item)
		if paying[player] then
			paying[player][info.ProductId] = nil
		end
		Risk.bought(kept)
	end
	return if Data.landed(player, id, Shop.WAIT) then DONE else LATER
end

function Shop.start()
	Bases.more.buy = Shop.buy
	Bases.more.extra = Shop.extra
	Bases.more.rush = Shop.rush
	Bases.more.luck = Shop.luck
	MarketplaceService.ProcessReceipt = Shop.receipt
	Bases.onOpened = function(player: Player)
		task.spawn(Risk.arrived, player)
		task.spawn(allowed, player)
	end
	MarketplaceService.PromptProductPurchaseFinished:Connect(function(id: number, product: number, bought: boolean)
		local player = Players:GetPlayerByUserId(id)
		if player and bought then
			local list = paying[player] or {}
			list[product] = os.clock()
			paying[player] = list
		elseif player then
			-- (They thought better of it, or it didn't go through: nothing's owed, and they can ask again.)
			asked[player] = nil
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		asked[player], paying[player] = nil, nil
	end)
end

return Shop
