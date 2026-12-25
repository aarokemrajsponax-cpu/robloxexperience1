--!strict
-- What's sold for Robux: a few trails and auras, only for show. Never money, cocoons, or anything
-- that helps in a round. A thing goes on sale when its product number from create.roblox.com is put in
-- Config.Styles; until then nobody sees it.
--
-- A purchase becomes a thing in one place, here, from the receipt Roblox's servers hand to ours. It's
-- safe to be handed the same receipt any number of times: its number is kept in the player's save, in
-- the same write as the thing itself, and Roblox is only told "done" once that save has landed.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Guard = require(script.Parent.Parent.Guard)
local Bases = require(script.Parent.Bases)
local Data = require(script.Parent.Data)
local Risk = require(script.Parent.Risk)

local Shop = {}
Shop.WAIT = 20 -- seconds for a save to open, or to land

local DONE, LATER = Enum.ProductPurchaseDecision.PurchaseGranted, Enum.ProductPurchaseDecision.NotProcessedYet

-- Which style a product is. (Two with the same number: neither, rather than a guess.)
local function styleOf(product: number): string?
	local found: string? = nil
	for name, s in Config.Styles do
		if s.product == product and product > 0 then
			if found then
				return nil
			end
			found = name
		end
	end
	return found
end

local asked: { [Player]: number } = {}

-- They'd like to buy something: Roblox's own window opens, if it's all right.
function Shop.buy(player: Player, about: unknown)
	local name = Guard.name(about)
	local style = if name then Config.Styles[name] else nil
	local save = Bases.saveOf(player)
	if not name or not style or not save or (style.product or 0) <= 0 or save.styles[name] then
		return
	end
	local now = os.clock()
	if now - (asked[player] or -10) < 2 then
		return
	end
	asked[player] = now
	if Risk.of(player) >= 2 then
		Bases.show(player, "paused")
		return
	end
	task.spawn(function()
		pcall(function()
			MarketplaceService:PromptProductPurchase(player, style.product :: number)
		end)
	end)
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
	local name = styleOf(info.ProductId)
	local player = Players:GetPlayerByUserId(info.PlayerId)
	if not name then
		warn("[Shop] Somebody bought product " .. info.ProductId .. ", which isn't in Config.Styles. Roblox will offer the receipt again.")
		return LATER
	elseif not player or id == "" or #id > 100 then
		return LATER
	end
	local save = saveFor(player)
	if not save then
		return LATER
	end
	if not table.find(save.receipts, id) then
		if save.styles[name] then
			-- (Shouldn't happen: the button's gone once it's theirs. The owner can put it right.)
			warn("[Shop] " .. player.Name .. " paid twice for " .. name .. " (" .. id .. ").")
		end
		table.insert(save.receipts, id)
		while #save.receipts > 60 do
			table.remove(save.receipts, 1)
		end
		Bases.award(player, name)
		Risk.bought(save)
	end
	return if Data.landed(player, id, Shop.WAIT) then DONE else LATER
end

function Shop.start()
	Bases.more.buy = Shop.buy
	MarketplaceService.ProcessReceipt = Shop.receipt
	Bases.onOpened = function(player: Player)
		task.spawn(Risk.arrived, player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		asked[player] = nil
	end)
end

return Shop
