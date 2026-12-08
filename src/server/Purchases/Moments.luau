--!strict
-- (Build 122) Two moments bought with Robux, each for everyone in the room:
--   Freeze the Guards     (Steal a Luxe, 129) every guard in the residence stands frozen for two
--                         minutes: no patrols, no chases, no catches. Cameras and lasers still watch.
--   Open the Executive    (the Executive Suite, 299) a heist now, not at the top of the hour:
--                         joining opens at once and the lift goes down two minutes later.
--
-- Like the Grand Prix's Open Now: a credit held is spent at once; otherwise Roblox's purchase
-- window opens and the receipt's credit is spent straight after. If the moment can't happen when
-- the receipt arrives (the buyer left the residence, a heist opened by itself meanwhile), the
-- credit is kept for the next time, and the guest is told. Nothing paid for is ever lost.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Names = require(ReplicatedStorage.Shared.Names)
local ProductConfig = require(ReplicatedStorage.Shared.ProductConfig)
local Profiles = require(script.Parent.Parent.Profiles)
local Catalog = require(script.Parent.Catalog)
local Grants = require(script.Parent.Grants)
local Perks = require(script.Parent.Perks)
local Store = require(script.Parent.Store)

local Moments = {}

Moments.KEYS = { freeze = "luxeFreezeGuards", heist = "executiveOpenNow" } :: { [string]: string }
Moments.NAMES = { freeze = "Freeze the Guards", heist = "Open the Executive Suite" } :: { [string]: string }

function Moments.credit(kind: string): string
	return "moment_" .. kind
end

-- Set by the attractions: whether the moment can happen for this guest now (and if not, why), and
-- making it happen (true if it did). `by` is the buyer's name, for the room to hear.
Moments.can = {
	freeze = function(_player: Player): (boolean, string?)
		return false, "Not just now."
	end,
	heist = function(_player: Player): (boolean, string?)
		return false, "Not just now."
	end,
} :: { [string]: (Player) -> (boolean, string?) }
Moments.apply = {
	freeze = function(_player: Player, _by: string): boolean
		return false
	end,
	heist = function(_player: Player, _by: string): boolean
		return false
	end,
} :: { [string]: (Player, string) -> boolean }

function Moments.held(player: Player, kind: string): number
	local data = Profiles.get(player)
	return if data then Perks.credits(data, Moments.credit(kind)) else 0
end

function Moments.price(kind: string): number
	local key = Moments.KEYS[kind]
	local e = key and ProductConfig.byKey[key]
	return (key and Catalog.price(key)) or (if e then e.Pricing.ReferencePrice else 0)
end

function Moments.onSale(kind: string): boolean
	local key = Moments.KEYS[kind]
	return key ~= nil and Store.sellable(key) ~= nil
end

-- Spends a held credit on the moment now (true if it happened).
local function spend(player: Player, data: Profiles.Data, kind: string): boolean
	local key = Moments.KEYS[kind]
	if not Perks.use(player, data, Moments.credit(kind), key) then
		return false
	end
	local ok = false
	local fine = pcall(function()
		ok = Moments.apply[kind](player, Names.of(player))
	end)
	if not fine or not ok then
		Perks.add(data, Moments.credit(kind), 1)
		ok = false
	end
	Perks.push(player)
	return ok
end

-- A guest pressed the moment's key: a credit held is spent at once; otherwise the purchase window.
function Moments.ask(player: Player, kind: string): { [string]: any }
	local key = Moments.KEYS[kind]
	local data = Profiles.get(player)
	if not key or not data then
		return { ok = false, why = "Not just now." }
	end
	local can, why = Moments.can[kind](player)
	if not can then
		return { ok = false, why = why or "Not just now." }
	end
	if Perks.credits(data, Moments.credit(kind)) > 0 then
		local done = spend(player, data, kind)
		return { ok = done, used = done, why = if done then nil else "Not just now." }
	end
	local sell = Store.sellable(key)
	if not sell then
		return { ok = false, why = "That isn't on sale yet." }
	end
	local ok, why2 = Store.prompt(player, sell, kind)
	return { ok = ok, prompted = ok, why = why2 }
end

local function grant(ctx: Grants.Context)
	local kind = ctx.product.Reward.Kind
	if type(kind) ~= "string" or not Moments.KEYS[kind :: string] then
		error("not a moment: " .. tostring(kind))
	end
	local k = kind :: string
	Perks.add(ctx.data, Moments.credit(k), 1)
	local player, data = ctx.player, ctx.data
	ctx:after(function()
		local can = Moments.can[k](player)
		if not (can and spend(player, data, k)) then
			Perks.tell(player, { op = "notice", title = Moments.NAMES[k], line = "Kept for you: press it again when you're back and it can happen." })
		end
		Perks.push(player)
	end)
end

function Moments.start()
	Grants.register("moment", grant)
	Perks.contributors.moments = function(_player: Player, data: Profiles.Data): any
		return { freeze = Perks.credits(data, Moments.credit("freeze")), heist = Perks.credits(data, Moments.credit("heist")) }
	end
end

return Moments
