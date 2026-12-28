--!strict
-- What's sold for Robux, and the only file to change to put something on sale:
--
--   1. On create.roblox.com open your experience, then Monetization, then Developer Products, and
--      make one for each thing below. (Its name, picture and price are what Roblox shows.)
--   2. Roblox gives each one a number. Put it here as its `product`, then publish the game again.
--
-- At 0 a thing isn't on sale and nobody sees it. Nothing here is ever free, for anybody, the owner too.
-- `robux` is only a price to start from: what anybody really pays is what you set on Roblox.
-- `picture`: the product's own picture on Roblox, drawn big on its card in the shop.
-- Money and cocoons are never sold. Hatch Now and Warm Nests only shorten the wait for cocoons a player
-- already has: what comes out is as it always was.

export type Item = {
	id: string,
	kind: string, -- "weapon", "ability", "time", "hatch", "auto", "warm", "pack", "season" or "style"
	gives: string?, -- its name in Config (Weapons, Abilities or Styles)
	count: number?, -- how many (Extra Time)
	with: { string }?, -- the styles that come in it (the Starter Pack)
	product: number,
	robux: number,
	picture: number,
}

local Products = {}

Products.list = {
	-- Weapons: a good deal better than the ones money buys. Kept for good.
	{ id = "Moon", kind = "weapon", gives = "Moon", product = 3752225002, robux = 599, picture = 114401093057633 },
	{ id = "Storm", kind = "weapon", gives = "Storm", product = 3752225669, robux = 799, picture = 129504341779615 },
	-- Hacker powers and the bodyguard: each fills one of the four ability slots. Kept for good.
	{ id = "Guard", kind = "ability", gives = "Guard", product = 3752225997, robux = 699, picture = 108263710243201 },
	{ id = "Glitch", kind = "ability", gives = "Glitch", product = 3752226287, robux = 999, picture = 124288627765168 },
	{ id = "Freeze", kind = "ability", gives = "Freeze", product = 3752226682, robux = 1499, picture = 137412465947914 },
	-- 30 more seconds on the clock. Used up, one a time.
	{ id = "Time1", kind = "time", count = 1, product = 3752227070, robux = 49, picture = 101084534352658 },
	{ id = "Time5", kind = "time", count = 5, product = 3752227523, robux = 199, picture = 75489680275636 },
	-- Every cocoon in their nests is ready at once. Used up, once a time.
	{ id = "Hatch", kind = "hatch", product = 3752299437, robux = 59, picture = 96568964140830 },
	-- What their pets earn comes to them by itself, with no walk to the pad. The same money, no more of
	-- it: only the errand is gone. Kept for good.
	{ id = "Auto", kind = "auto", product = 3753631805, robux = 249, picture = 112700672925901 },
	-- Every cocoon hatches in half the time, from now on. Kept for good. (It has Hatch Now's picture.)
	{ id = "Warm", kind = "warm", product = 0, robux = 399, picture = 96568964140830 },
	-- Things sold one by one below and above, together for less. Once each, and only for somebody who has
	-- neither of the two styles yet: nobody pays for a thing twice.
	{ id = "Pack", kind = "pack", with = { "Velvet", "Emerald" }, count = 5, product = 0, robux = 249, picture = 75489680275636 },
	-- The season's own trail or aura: whichever is on sale the day it's bought. One number does all
	-- thirteen (Shared/SeasonList). Kept for good.
	{ id = "Season", kind = "season", product = 3752228045, robux = 249, picture = 138635847636530 },
	-- Only for show.
	{ id = "Velvet", kind = "style", gives = "Velvet", product = 3752228335, robux = 99, picture = 85441037998675 },
	{ id = "Emerald", kind = "style", gives = "Emerald", product = 3752228613, robux = 149, picture = 97807260437698 },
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
