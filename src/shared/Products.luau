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
-- Money and cocoons are never sold. Hatch Now only ends the wait for cocoons a player already has: what
-- comes out is as it always was. A Luck Booster is the one thing here that changes what comes out of one: how
-- big the pet is. Roblox calls that a paid random item, so what each size's chance is with it, as a percentage, is on
-- the screen wherever one can be bought or used (UI/Menus, worked out by Shared/Luck), and where Roblox
-- doesn't allow it, it isn't there.

export type Item = {
	id: string,
	kind: string, -- "weapon", "ability", "time", "hatch", "auto", "storm", "luck", "pack", "season" or "style"
	gives: string?, -- its name in Config (Weapons, Abilities or Styles)
	count: number?, -- how many (Extra Time)
	times: number?, -- how many times as lucky (a Luck Booster)
	with: { { kind: string, gives: string } }?, -- what's in it (a pack)
	title: string?, -- a pack's name, or a Luck Booster's, the same as its product's on Roblox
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
	-- Ten minutes of Cocoon Storm, for everybody in the server, and everybody's told who called it. Used up,
	-- once a time. What it does is what the one every hour does: more to fight for, for whoever wins it.
	{ id = "Call", kind = "storm", product = 3754902964, robux = 149, picture = 71744808682964 },
	-- Luck Boosters: one cocoon, opened with every size so many times as likely (Shared/Luck). Used up, one a cocoon.
	{ id = "Luck1", kind = "luck", times = 1_000, title = "x1,000 Luck", product = 0, robux = 99, picture = 0 },
	{ id = "Luck2", kind = "luck", times = 100_000, title = "x100,000 Luck", product = 0, robux = 349, picture = 0 },
	{ id = "Luck3", kind = "luck", times = 10_000_000, title = "x10,000,000 Luck", product = 0, robux = 999, picture = 0 },
	-- The raccoon who robbed them on their first day, on their side now: Bandit himself, his bag of loot
	-- for a weapon, and a scarf like his. None of it is to be had any other way. Once each, kept for good.
	{ id = "Pack", kind = "pack", title = "Pioneer Pet Pack", with = { { kind = "style", gives = "Bandit" }, { kind = "weapon", gives = "Loot" }, { kind = "style", gives = "Scarf" } }, product = 3754493378, robux = 199, picture = 103653602149774 },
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
		for _, x in item.with or ({} :: { { kind: string, gives: string } }) do
			if x.kind == kind and x.gives == name then
				return item
			end
		end
	end
	return nil
end

-- The Luck Boosters, weakest first.
Products.boosters = {} :: { Item }
for _, item in Products.list do
	if item.kind == "luck" then
		table.insert(Products.boosters, item)
	end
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
