--!nocheck
-- (Build 117) Everything the house sells for Gilt, 7.5 times what it was (the owner's call), shown
-- and charged the same: the Boutique and its Market, boosters, the Lucky Boxes, the Suite's pieces
-- and its Infinity Pool, the Stealth Toolkit, Steal a Luxe's upgrades, the Island Key, its liveries,
-- lights and craft, and a Circle's founding. Gems and Robux are untouched; the season's currency
-- (Candy Canes and the rest) is its own.
--
-- Usage (from the repo root):  rojo sourcemap default.project.json -o sourcemap.json
--                              lune run tests/prices.luau

local H = require("./harness")
local check, module = H.check, H.module

local Config = module("ReplicatedStorage", "Shared", "Config")
local Fortune = module("ReplicatedStorage", "Shared", "Fortune")
local Boutique = module("ReplicatedStorage", "Shared", "Boutique")
local LuckyBoxes = module("ReplicatedStorage", "Shared", "LuckyBoxes")
local Suite = module("ReplicatedStorage", "Shared", "Suite")
local Executive = module("ReplicatedStorage", "Shared", "Executive")
local Island = module("ReplicatedStorage", "Shared", "Island")
local Craft = module("ReplicatedStorage", "Shared", "IslandCraft")
local Voice = module("ReplicatedStorage", "Shared", "Voice")
local Fests = module("ReplicatedStorage", "Shared", "Fests")

local function near(a, b)
	-- (Prices round to a figure that reads well: to 500 above ten thousand.)
	return math.abs(a - b) <= math.max(1, b * 0.01)
end

check("the raise is the owner's 7.5", Config.data.Gilt.priceRaise == 7.5 and Fortune.raised() == 7.5)
check("...on top of the house's 1.25", Fortune.price(1000) == 9400 and Fortune.price(10000) == 94000)
check("Fortune.raise: 7.5 times, rounded to read well", Fortune.raise(57000) == 427500 and Fortune.raise(0) == 0)

-- The Market's brainrots.
for rarity, base in Boutique.MarketPrice do
	local want = base * Fortune.scale() * 1.25 * 7.5
	check("a " .. rarity .. " brainrot at the Market: 7.5 times the earlier price", near(Boutique.marketGilt(rarity), want), Boutique.marketGilt(rarity))
end

-- The Lucky Boxes: 7.5 times, and the Concierge quotes the real figures.
local answer
for _, q in Voice.Concierge.questions do
	if q.id == "luckyBoxes" then
		answer = q.a
	end
end
for _, id in LuckyBoxes.Order do
	local b = LuckyBoxes.Boxes[id]
	check("the " .. id .. " box's Gilt price is in the Concierge's answer", answer ~= nil and string.find(answer, Fortune.format(b.gilt), 1, true) ~= nil, b.gilt)
	check("...and its Gem price unchanged", b.gems ~= nil and b.gems < 1000, b.gems)
end

check("the Infinity Pool: 427,500 Gilt (Gems unchanged: 150)", Suite.Pool.gilt == 427500 and Suite.Pool.gems == 150)
local veil = Executive.toolById.veil
check("the Stealth Toolkit: 7.5 times (the Shadow Veil from 337,500)", veil.prices[1] == 337500 and veil.prices[3] == 2250000, veil.prices[1])
local ok = true
for _, list in { Island.Liveries, Island.Themes } do
	for _, x in list do
		if x.gilt and x.gilt % 500 ~= 0 then
			ok = false
		end
	end
end
check("the island's liveries and lights at the raised prices (to the nearest 500)", ok and Island.themeById.azure.gilt == 60000 and Island.themeById.moonlit.gilt == 150000, Island.themeById.azure.gilt)
check("the island's craft at the raised prices", Craft.KINDS.jetski.gilt == 450000, Craft.KINDS.jetski.gilt)
check("the season's currency's prices are its own (not Gilt, not raised)", Fests.BRAINROT_PRICE == 600 and Fests.Price.Common == 60)

H.finish()
