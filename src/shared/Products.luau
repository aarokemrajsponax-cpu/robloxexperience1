--!strict
-- What's sold for Robux, and the only file to change to put something on sale:
--
--   1. On create.roblox.com open your experience, then Monetization, then Developer Products, and
--      make one for each thing below. (Its name, picture and price are what Roblox shows.)
--   2. Roblox gives each one a number. Put it here as its `product`, then publish the game again.
--
-- At 0 a thing isn't on sale and players never see it. The owner does, and can take it for nothing to
-- try it. `robux` is only a price to start from: what anybody really pays is what you set on Roblox.
-- Money and cocoons are never sold. Hatch Now only shortens the wait for cocoons a player already has:
-- what comes out is as it always was.

export type Item = {
	id: string,
	kind: string, -- "weapon", "ability", "time", "hatch", "season" or "style"
	gives: string?, -- its name in Config (Weapons, Abilities or Styles)
	count: number?, -- how many (Extra Time)
	product: number,
	robux: number,
}

local Products = {}

Products.list = {
	-- Weapons: a good deal better than the ones money buys. Kept for good.
	{ id = "Moon", kind = "weapon", gives = "Moon", product = 3752225002, robux = 599 },
	{ id = "Storm", kind = "weapon", gives = "Storm", product = 3752225669, robux = 799 },
	-- Hacker powers and the bodyguard: each fills one of the two ability slots. Kept for good.
	{ id = "Guard", kind = "ability", gives = "Guard", product = 3752225997, robux = 699 },
	{ id = "Glitch", kind = "ability", gives = "Glitch", product = 3752226287, robux = 999 },
	{ id = "Freeze", kind = "ability", gives = "Freeze", product = 3752226682, robux = 1499 },
	-- 30 more seconds on the clock. Used up, one a time.
	{ id = "Time1", kind = "time", count = 1, product = 3752227070, robux = 49 },
	{ id = "Time5", kind = "time", count = 5, product = 3752227523, robux = 199 },
	-- Every cocoon in their nests is ready at once. Used up, once a time.
	{ id = "Hatch", kind = "hatch", product = 0, robux = 49 },
	-- The season's own trail or aura: whichever is on sale the day it's bought. One number does all
	-- thirteen (Shared/SeasonList). Kept for good.
	{ id = "Season", kind = "season", product = 3752228045, robux = 249 },
	-- Only for show.
	{ id = "Velvet", kind = "style", gives = "Velvet", product = 3752228335, robux = 99 },
	{ id = "Emerald", kind = "style", gives = "Emerald", product = 3752228613, robux = 149 },
} :: { Item }

Products.byId = {} :: { [string]: Item }
for _, item in Products.list do
	Products.byId[item.id] = item
end

-- Which of them a product number is. (Two with the same number: neither, rather than a guess.)
function Products.of(product: number): Item?
	local found: Item? = nil
	for _, item in Products.list do
		if item.product == product and product > 0 then
			if found then
				return nil
			end
			found = item
		end
	end
	return found
end

-- What sells a weapon, an ability or a style, if anything does. (Every season's style is the one thing.)
function Products.selling(kind: string, name: string): Item?
	for _, item in Products.list do
		if item.kind == kind and item.gives == name then
			return item
		end
	end
	return nil
end

-- Whether there's anything at all to buy.
function Products.any(): boolean
	for _, item in Products.list do
		if item.product > 0 then
			return true
		end
	end
	return false
end

return Products
