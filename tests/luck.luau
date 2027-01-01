-- How big a pet comes out, the luck behind it, and the Luck Boosters: the sums by themselves, and then the real server
-- with a real screen. lune run tests/luck.luau [touch]
local Load = require("./load")
local check = Load.check
local Config = Load.module("src/shared/Config")
local Economy = Load.module("src/shared/Economy")
local Luck = Load.module("src/shared/Luck")
local Pets = Load.module("src/shared/Pets")
local Products = Load.module("src/shared/Products")
local BOOSTS = { 1, 1e3, 1e5, 1e7 }
local KINDS = {}
for rarity in Config.Rarities do
	table.insert(KINDS, rarity)
end

---------------------------------------------------------------------------------------------------
-- 1. Sizes: in a coat's word, in a name, in what a pet earns
---------------------------------------------------------------------------------------------------
do
	local lost, n = {}, 0
	local function each(list)
		local out = { false }
		for name in list do
			table.insert(out, name)
		end
		return out
	end
	for _, finish in each(Config.Finishes) do
		for _, mutation in each(Config.Mutations) do
			for _, size in each(Config.Sizes) do
				n += 1
				local pet = { finish = finish or nil, mutation = mutation or nil, size = size or nil }
				local coat = Pets.coat(pet)
				local a, b, c = Pets.split(coat)
				if a ~= pet.finish or b ~= pet.mutation or c ~= pet.size or Pets.bare(coat) ~= Pets.coat({ finish = pet.finish, mutation = pet.mutation }) or (coat and string.find(coat, "[:,|]")) then
					table.insert(lost, tostring(coat))
				end
			end
		end
	end
	check("every coat there can be goes into one word and comes out the same", #lost == 0 and n == 3 * (#each(Config.Mutations)) * 6, table.concat(lost, " "))
	check("...the words from before there were sizes read as they did", Pets.coat({ finish = "Gold", mutation = "Molten" }) == "Gold+Molten" and Pets.split("Gold") == "Gold" and select(2, Pets.split("+Molten")) == "Molten" and select(3, Pets.split("Gold+Molten")) == nil and Pets.coat({}) == nil and Pets.split("") == nil)
	check("...with a size they're as they should be", Pets.coat({ finish = "Gold", mutation = "Molten", size = "Titanic" }) == "Gold+Molten@Titanic" and Pets.coat({ size = "Huge" }) == "@Huge" and select(3, Pets.split("@Huge")) == "Huge" and Pets.split("@Huge") == nil)
	check("...and nonsense is nothing", select(3, Pets.split("Gold@Enormous")) == nil and Pets.split("Gold@Enormous") == "Gold" and Pets.split("@@@") == nil and Pets.scale("@Enormous") == 1)
	check("it's in the name, in front", Pets.title("fox", "Gold@Titanic") == "Titanic " .. Pets.title("fox", "Gold") and Pets.title("fox", "@Big") == "Big " .. Pets.byId.fox.name)
	local one = { uid = 1, id = "fox", level = 1 }
	local was, right = 0, true
	for _, size in Luck.SIZES do
		one.size = size
		local earns, asWord = Economy.petIncome(one), Economy.petIncome({ uid = 0, id = "fox", level = 1, finish = "@" .. size })
		right = right and math.abs(earns - Pets.income("fox") * Config.Sizes[size].worth) < 1e-6 and asWord == earns and earns > was and Pets.scale("@" .. size) > Pets.scale("@" .. size, true) and Pets.scale("@" .. size, true) > 1
		was = earns
	end
	check("a bigger one earns more, by what the page says, and stands bigger", right)
	check("...though never too big for its stand", Pets.scale("@Titanic", true) <= 1.5)
	local list = { { uid = 1, id = "pup", level = 1, size = "Titanic" }, { uid = 2, id = "pup", level = 1, size = "Big" }, { uid = 3, id = "pup", level = 1 }, { uid = 4, id = "pup", level = 9 } }
	check("fusing takes the smallest of the others first", Economy.twins(list, list[3])[1].uid == 4 and Economy.twins(list, list[3])[3].uid == 1)
	check("...and keeps the biggest size", Economy.bigger("Big", "Massive") == "Massive" and Economy.bigger(nil, "Big") == "Big" and Economy.bigger("Huge", nil) == "Huge" and Economy.bigger(nil, nil) == nil)
	local goes = {}
	for _, p in Economy.tradable(list, 0, "Common") do
		goes[p.uid] = true
	end
	check("one that's Massive or bigger is never traded up", not goes[1] and goes[2] and goes[3])
	check("...and its odds are in the one in how many", math.abs(Pets.oneIn("fox", "@Huge") * Luck.odds(Pets.byId.fox.rarity).Huge / Pets.oneIn("fox") - 1) < 1e-9)
end

---------------------------------------------------------------------------------------------------
-- 2. The odds
---------------------------------------------------------------------------------------------------
do
	local sums, gates, worst = true, true, 0
	for _, rarity in KINDS do
		local all = 0
		for k = 1, Config.Luck.most do
			all += Luck.through(rarity, k)
		end
		gates = gates and math.abs(all - 1) < 1e-12 and Luck.through(rarity, 0) == 0
		for _, boost in BOOSTS do
			local sum = 0
			for _, chance in Luck.odds(rarity, boost) do
				sum += chance
				sums = sums and chance >= 0 and chance <= 1
			end
			worst = math.max(worst, math.abs(sum - 1))
		end
	end
	check("the chances of every size, and of none, come to 100% for every kind and every booster", sums and worst < 1e-9, worst)
	check("...and so do the chances of every number of gates", gates)
	check("eight gates is x43,046,721", Luck.times(8) == 43046721 and Luck.times(3) == 729 and Luck.times(2, 1000) == 81000)
	-- Against what's rolled.
	local random = Load.Random.new(77)
	local off = {}
	for _, x in { { "Common", 1 }, { "Rare", 1 }, { "Blessed", 1 }, { "Rare", 1e3 }, { "Rare", 1e5 }, { "Blessed", 1e5 } } do
		local rarity, boost, count = x[1], x[2], {}
		local rolls = if x[1] == "Rare" and boost == 1 then 1_000_000 else 250_000
		for _ = 1, rolls do
			local name = Luck.size(Luck.times(Luck.gates(rarity, random:NextNumber()), boost), random:NextNumber()) or "None"
			count[name] = (count[name] or 0) + 1
		end
		for name, chance in Luck.odds(rarity, boost) do
			local want, got = chance * rolls, count[name] or 0
			if math.abs(got - want) > 5 * math.sqrt(want * (1 - chance)) + 3 then
				table.insert(off, string.format("%s x%d %s: %d, not %.1f", rarity, boost, name, got, want))
			end
		end
	end
	check("a million rolls, and more: as many of each size as the odds say", #off == 0, table.concat(off, "; "))
	-- (The ones too rare to turn up in a million: where exactly the line is.)
	local edge = true
	for _, name in Luck.SIZES do
		for gates = 1, 8 do
			local times = Luck.times(gates)
			local at = Luck.at(times)
			local over = 0
			for _, other in Luck.SIZES do
				over += if Config.Sizes[other].order > Config.Sizes[name].order then at[other] else 0
			end
			if at[name] > 1e-9 then
				edge = edge and Luck.size(times, over + at[name] * 0.01) == name and Luck.size(times, over + at[name] * 0.99) == name and Luck.size(times, over + at[name] * 1.01 + 1e-12) ~= name
			end
		end
	end
	check("...and each has exactly its own share of the numbers there are, however small", edge)
	local better, titanic = true, 0
	for _, boost in BOOSTS do
		for k = 2, #Economy.RARITIES do
			local a, b = Luck.odds(Economy.RARITIES[k - 1], boost), Luck.odds(Economy.RARITIES[k], boost)
			local x, y = 0, 0
			for n = #Luck.SIZES, 1, -1 do
				x, y = x + a[Luck.SIZES[n]], y + b[Luck.SIZES[n]]
				better = better and y >= x - 1e-12
			end
		end
	end
	check("a finer cocoon never has less to hope for, and a stronger booster never does less", better and (function()
		for _, rarity in KINDS do
			for k = 2, #BOOSTS do
				if Luck.odds(rarity, BOOSTS[k]).Titanic <= Luck.odds(rarity, BOOSTS[k - 1]).Titanic or Luck.lift(rarity, BOOSTS[k]) <= Luck.lift(rarity, BOOSTS[k - 1]) then
					return false
				end
			end
		end
		return true
	end)())
	local plain, lifted = 0, 0
	for _, rarity in Economy.RARITIES do
		local often = Pets.often(rarity)
		titanic += often * Luck.odds(rarity).Titanic
		for _, o in Economy.odds(rarity) do
			plain += often * o.chance * Pets.income(o.id)
			lifted += often * o.chance * Pets.income(o.id) * Luck.lift(rarity)
		end
	end
	local lift = lifted / plain
	check("with no boosters, what an average pet earns is up by no more than a fifth", lift > 1.05 and lift <= 1.2, string.format("x%.3f", lift))
	check("a Titanic can happen to anybody, and hardly ever does", titanic > 0 and titanic < 1e-6 and Luck.odds("Common").Titanic > 1e-8 and Luck.odds("Blessed").Titanic < 1 / 1000, string.format("1 in %d", 1 / titanic))
	local wrong = {}
	for _, rarity in KINDS do
		for _, boost in BOOSTS do
			for name, chance in Luck.odds(rarity, boost) do
				local said = Luck.percent(chance)
				local n = tonumber((string.gsub(said, "%%", "")))
				if not n or (chance > 0 and n == 0) or (chance < 1 and n >= 100) or math.abs(n / 100 - chance) > math.max(chance * 0.06, 5e-4) then
					table.insert(wrong, rarity .. " " .. name .. " " .. said)
				end
			end
		end
	end
	check("every chance is written as it is: never nothing, or certain, when it isn't", #wrong == 0 and Luck.percent(0) == "0%" and Luck.percent(1) == "100%" and Luck.percent(0.99999) == "99.9%" and Luck.percent(0.0213) == "2.13%" and Luck.percent(6.9e-7) == "0.000069%", table.concat(wrong, "; "))
	check("what's said to be certain is", Luck.least("Common") == nil and Luck.least("Rare", 1e3) == "Huge" and Luck.odds("Rare", 1e3).Big == 0 and Luck.least("Blessed", 1e7) == "Titanic" and Luck.odds("Blessed", 1e7).Titanic == 1)
end

---------------------------------------------------------------------------------------------------
-- 3. On the real server, with a real screen
---------------------------------------------------------------------------------------------------
-- (A save from before any of this.)
do
	local save = Load.copy(Load.module("src/server/Services/Data").TEMPLATE)
	save.fresh, save.step, save.money, save.won, save.opened, save.rides, save.reached = false, 0, 5000, 4, 9, 9, 9
	save.pets = { { uid = 1, id = "lion", level = 3, finish = "Gold", mutation = "Molten" }, { uid = 2, id = "pup", level = 1 } }
	save.found = { lion = 1, pup = 1 }
	save.nextPet, save.seen = 3, 5000
	save.luck, save.biggest = nil, nil
	Load.saves["501"] = save
end
for _, item in Products.list do
	item.product = 0
end
local Play = require("./play")
local ava, tick, find, press, save = Play.ava, Play.tick, Play.find, Play.press, Play.save
local Bases, Data = Load.module("src/server/Services/Bases"), Load.module("src/server/Services/Data")
local Plot = Load.module("src/shared/Plot")
local Panel = Load.module("src/client/UI/Panel")
local Menus = Load.module("src/client/UI/Menus")
local Net = Load.dm:GetService("ReplicatedStorage")
local Workspace = Load.dm:GetService("Workspace")
local Market = Load.services.MarketplaceService
local B1, B2, B3 = Products.byId.Luck1, Products.byId.Luck2, Products.byId.Luck3

tick(3)
do
	local s = save()
	check("an old save opens as it was, and nobody in it has a size", #s.pets == 2 and s.pets[1].finish == "Gold" and s.pets[1].mutation == "Molten" and s.pets[1].level == 3 and s.pets[1].size == nil and next(s.luck) == nil and next(s.biggest) == nil)
	Load.saves["777"] = {
		pets = { { uid = 1, id = "pup", level = 1, size = "Titanic" }, { uid = 2, id = "pup", level = 1, size = "Enormous" }, { uid = 3, id = "pup", level = 1, size = 9 }, { uid = 4, id = "pup", level = 1, finish = "Gold", size = "None" } },
		luck = { Luck1 = 3, Luck2 = -4, Luck3 = 0 / 0, Moon = 5, Time1 = 2, Nothing = 7, [4] = 4 }, biggest = { pup = "Titanic", fox = "Enormous", nobody = "Big", lion = 4 },
	}
	local bo = Load.Instance.new("Player")
	bo.Name, bo.DisplayName, bo.UserId = "Bo", "Bo", 777
	Load.server = true
	table.insert(Load.players, bo)
	Load.joined:Fire(bo)
	Load.server = false
	tick(1)
	local b = Bases.saveOf(bo)
	check("a spoiled one: sizes there are stay, and nothing else does", b.pets[1].size == "Titanic" and b.pets[2].size == nil and b.pets[3].size == nil and b.pets[4].size == nil and b.pets[4].finish == "Gold" and b.biggest.pup == "Titanic" and b.biggest.fox == nil and b.biggest.nobody == nil and b.biggest.lion == nil)
	local many = 0
	for id, n in b.luck do
		many += n
		assert(Products.byId[id].kind == "luck")
	end
	check("...and boosters are whole numbers of ones there are", b.luck.Luck1 == 3 and many == 3)
	tick(1)
	check("everybody's told how big it is", string.find(Net.Homes["Home" .. bo:GetAttribute("Base")]:GetAttribute("Pets"), "1:pup:1:@Titanic:", 1, true) ~= nil, Net.Homes["Home" .. bo:GetAttribute("Base")]:GetAttribute("Pets"))
	Load.server = true
	table.remove(Load.players, table.find(Load.players, bo))
	Load.left:Fire(bo)
	Load.server = false
	tick(0.5)
	check("...and it's still that big when they've gone", Load.saves["777"].pets[1].size == "Titanic" and Load.saves["777"].luck.Luck1 == 3)
end

-- What the server told this screen since the last time it was asked.
local function told(kind)
	local last = nil
	for _, s in Load.sent do
		if s.name == "Show" and s.args[1].kind == kind then
			last = s.args[1]
		end
	end
	return last
end
local function ask(what, about)
	Load.server = true
	Bases.ask(ava, what, about)
	Load.server = false
end
local function pay(item, id)
	Load.server = true
	local answer = Market.ProcessReceipt({ PlayerId = 501, ProductId = item.product, PurchaseId = id }).Name
	Load.server = false
	return answer
end
local function cocoon(nest, rarity, wait)
	table.insert(save().hatching, { nest = nest, rarity = rarity, opens = Workspace:GetServerTimeNow() + (wait or -5), of = 60 })
	Load.server = true
	Bases.touch(ava)
	Load.server = false
end
local function at(nest)
	Play.stand(Plot.Nests[nest] + Load.Vector3.new(-4, -0.6, 0))
end
local function button()
	return find("Home/Luck")
end
local function clear()
	Play.watch(30)
	tick(1)
	if Panel.current() then
		Panel.close()
	end
	table.clear(save().hatching)
	tick(1)
end
Play.stand(Plot.Arrive)
tick(2)
table.clear(save().hatching)
cocoon(1, "Rare")
at(1)
tick(1.5)
check("none on sale and none of theirs: nothing by the cocoon, and no page in the shop", find("Home/Use").Visible and not button().Visible and not Menus.lucky())
ask("buy", "Luck1")
tick(0.5)
check("...and nothing opens if it's asked for", #Load.prompts == 0)

for k, item in Products.boosters do
	item.product = 910000 + k
end
Menus.robux = function(product)
	return ({ 99, 349, 999 })[product - 910000]
end
-- Where Roblox doesn't allow it.
ava:SetAttribute("Rush", nil)
save().luck.Luck1 = 1
tick(1)
check("where it isn't allowed, there's nothing to see", not button().Visible and not Menus.lucky())
Menus.open("Shop")
tick(0.5)
Menus.tab("Luck")
tick(0.3)
check("...nor in the shop, whoever asks for the page", find("Panel/Shade/Window/Head/TabLuck") == nil and find("Panel/Shade/Window/Body/Luck1") == nil and find("Panel/Shade/Window/Body/RowTitanic") == nil)
Panel.close()
Load.prompts, Load.sent = {}, {}
tick(2.5)
ask("buy", "Luck2")
tick(2.5)
check("...and the server won't sell one", #Load.prompts == 0 and told("no") ~= nil)
ask("luck", { id = "Luck1", nest = 1 })
tick(0.5)
check("...or use one: it's kept for them", save().luck.Luck1 == 1 and #save().hatching == 1)
save().luck.Luck1 = nil
ava:SetAttribute("Rush", true)
tick(1)

-- Where it is.
check("by a cocoon that's ready there's a button for it", button().Visible and button().Face.Does.Text == "Luck Boosters", button().Face.Does.Text)
press("Home/Luck")
tick(0.6)
local function cell(column, row)
	local c = find("Panel/Shade/Window/Body/" .. column)
	local t = c and c:FindFirstChild(row)
	return t and t.Text
end
local function right(rarity)
	for _, x in { { "Plain", 1 }, { "Luck1", 1e3 }, { "Luck2", 1e5 }, { "Luck3", 1e7 } } do
		for name, chance in Luck.odds(rarity, x[2]) do
			if cell(x[1], name) ~= Luck.percent(chance) then
				return false, x[1] .. " " .. name .. " " .. tostring(cell(x[1], name))
			end
		end
	end
	return true
end
check("the chance of every size for this cocoon, without one and with each, before anything can be paid", Panel.current() == "Luck" and right("Rare"), select(2, right("Rare")))
check("...at the price Roblox gives", find("Panel/Shade/Window/Body/Luck2/GetLuck2").Face.Does.Text == "349" and find("Panel/Shade/Window/Body/Luck1/Use") == nil)
Load.prompts, Load.sent = {}, {}
press("Panel/Shade/Window/Body/Luck1/GetLuck1")
tick(1)
check("pressed: Roblox's own window, and nothing's theirs yet", #Load.prompts == 1 and Load.prompts[1].product == B1.product and (save().luck.Luck1 or 0) == 0)
check("paid for: one, once, however often the receipt comes", pay(B1, "l-1") == "PurchaseGranted" and pay(B1, "l-1") == "PurchaseGranted" and save().luck.Luck1 == 1 and #save().hatching == 1)
pay(B3, "l-2")
pay(B3, "l-3")
tick(1)
check("...and it can be used there and then", find("Panel/Shade/Window/Body/Luck1/Use") ~= nil and cell("Luck1", "Have") == "You have 1" and cell("Luck3", "Have") == "You have 2" and find("Panel/Shade/Window/Body/Luck2/Use") == nil)
-- Two quick taps aren't a yes.
press("Panel/Shade/Window/Body/Luck3/Use")
press("Panel/Shade/Window/Body/Luck3/Use")
tick(0.2)
check("a press asks them to be sure, and two quick ones don't count", find("Panel/Shade/Window/Body/Luck3/Use").Face.Does.Text == "Sure?" and save().luck.Luck3 == 2 and #save().hatching == 1)
check("...and it says what happens, and what's certain", string.find(find("Panel/Shade/Window/Body/Foot/Line").Text, "Rare cocoon with x10,000,000 luck", 1, true) ~= nil and string.find(find("Panel/Shade/Window/Body/Foot/Line").Text, "Colossal or bigger", 1, true) ~= nil, find("Panel/Shade/Window/Body/Foot/Line").Text)
tick(1)
Load.sent = {}
local pets = #save().pets
press("Panel/Shade/Window/Body/Luck3/Use")
tick(0.3)
do
	local e = told("hatched")
	local new = save().pets[#save().pets]
	check("sure: the cocoon opens, one booster's gone, and the pet's as big as it was sure to be", #save().pets == pets + 1 and #save().hatching == 0 and save().luck.Luck3 == 1 and save().luck.Luck1 == 1 and (new.size == "Colossal" or new.size == "Titanic") and Panel.current() == nil)
	check("the screen's told the size and the luck it really had", e ~= nil and e.size == new.size and e.luck.boost == 1e7 and e.luck.gates >= Config.Luck.gates.Rare.sure and e.luck.gates <= 8 and e.luck.times == Luck.times(e.luck.gates, 1e7) and (e.finish == nil or Config.Finishes[e.finish] ~= nil))
	check("...and it's in their book", save().biggest[new.id] == new.size)
	local heard = nil
	for _, s in Load.sent do
		if s.name == "News" and s.args[1].kind == "hatched" then
			heard = s.args[1]
		end
	end
	check("everybody hears about one that big, and that it had help", heard ~= nil and heard.size == new.size and heard.boost == 1e7 and select(3, Pets.split(heard.finish)) == new.size)
end
clear()

-- Never lost when nothing opens.
local function kept(name, about, before)
	save().luck = { Luck1 = 2, Luck2 = 1 }
	if before then
		before()
	end
	local had, waiting = #save().pets, #save().hatching
	ask("luck", about)
	tick(0.4)
	local whole = 0
	for _, n in save().luck do
		whole += n
	end
	check(name, whole == 3 and #save().pets == had and #save().hatching == waiting, whole .. " left")
end
at(1)
tick(0.6)
kept("a nest with nothing in it: the booster's kept", { id = "Luck1", nest = 1 })
cocoon(1, "Epic", 300)
kept("...a cocoon that isn't ready", { id = "Luck1", nest = 1 })
table.clear(save().hatching)
cocoon(1, "Epic")
do
	local list = save().pets
	local full = {}
	for k = 1, Config.Economy.petsMost do
		full[k] = { uid = 5000 + k, id = "pup", level = 1 }
	end
	save().pets = full
	kept("...no room for another pet", { id = "Luck1", nest = 1 })
	save().pets = list
end
Play.stand(Plot.Nests[1] + Load.Vector3.new(0, 0, -45))
tick(1)
kept("...one that's too far away", { id = "Luck1", nest = 1 })
at(1)
tick(1)
kept("...one they haven't got", { id = "Luck3", nest = 1 })
check("...nor is anything opened for it", #save().hatching == 1 and save().luck.Luck3 == nil)
local nonsense = { { id = "Moon", nest = 1 }, { id = "Hatch", nest = 1 }, { id = "Nobody", nest = 1 }, { id = 4, nest = 1 }, { id = "Luck1", nest = 0 / 0 }, { id = "Luck1", nest = 1e9 }, { id = "Luck1", nest = -1 }, { id = "Luck1", nest = 1.5 }, { id = "Luck1", nest = "1" }, { id = "Luck1" }, { nest = 1 }, { id = { "Luck1" }, nest = { 1 } }, { id = string.rep("Luck1", 400), nest = 1 } }
local held = true
for _, about in nonsense do
	save().luck = { Luck1 = 2 }
	ask("luck", about)
	tick(0.3)
	held = held and save().luck.Luck1 == 2 and #save().hatching == 1
end
for _, about in { "Luck1", 7, true } do
	ask("luck", about)
end
ask("luck")
tick(0.5)
check("nonsense from a cheat's own program does nothing at all", held and save().luck.Luck1 == 2 and #save().hatching == 1)
-- A luck they choose for themselves, and as many as they say.
do
	save().luck = { Luck1 = 1 }
	local had = #save().pets
	Load.sent = {}
	ask("luck", { id = "Luck1", nest = 1, times = 1e12, size = "Titanic", boost = 1e12, gates = 8, count = -5 })
	for _ = 1, 5 do
		ask("luck", { id = "Luck1", nest = 1 })
	end
	tick(0.4)
	local e = told("hatched")
	check("...what it does isn't up to them", e ~= nil and e.luck.boost == 1000 and e.luck.times == Luck.times(e.luck.gates, 1000))
	check("...and asked for five times at once, it's one cocoon and one booster", #save().pets == had + 1 and save().luck.Luck1 == 0)
end
clear()
-- Two cocoons, one booster.
do
	cocoon(1, "Common")
	cocoon(2, "Common")
	at(1)
	tick(0.6)
	save().luck = { Luck2 = 1 }
	local had = #save().pets
	ask("luck", { id = "Luck2", nest = 1 })
	ask("luck", { id = "Luck2", nest = 2 })
	tick(0.4)
	check("one booster is for one cocoon", save().luck.Luck2 == 0 and #save().pets == had + 1 and #save().hatching == 1)
	clear()
end
-- And without one.
do
	cocoon(1, "Common")
	at(1)
	tick(0.6)
	save().luck = { Luck2 = 1 }
	Load.sent = {}
	ask("open", 1)
	tick(0.4)
	local e = told("hatched")
	check("opened the usual way, a booster's left alone, and the luck's only the gates'", e ~= nil and e.luck.boost == nil and e.luck.times == Luck.times(e.luck.gates) and save().luck.Luck2 == 1)
	clear()
end

-- The shop, and as many as the bag holds.
do
	save().luck = { Luck2 = Config.Luck.hold }
	Load.prompts, Load.sent = {}, {}
	tick(2.5)
	ask("buy", "Luck2")
	tick(2.5)
	check("no more are sold than the bag holds", #Load.prompts == 0 and told("no") ~= nil)
	check("...but one that's been paid for always arrives", pay(B2, "l-9") == "PurchaseGranted" and save().luck.Luck2 == Config.Luck.hold + 1)
	tick(1)
	Menus.open("Shop")
	tick(0.5)
	press("Panel/Shade/Window/Head/TabLuck")
	tick(0.4)
	local first = find("Panel/Shade/Window/Body/Kind/Name").Text
	check("in the shop: the same chances, for any kind of cocoon", right(first) and find("Panel/Shade/Window/Body/Luck2/Nothing") ~= nil and find("Panel/Shade/Window/Body/Luck2/Use") == nil)
	press("Panel/Shade/Window/Body/Kind/After")
	tick(0.3)
	local next_ = find("Panel/Shade/Window/Body/Kind/Name").Text
	check("...a press away from each other", next_ ~= first and right(next_), next_)
	Panel.close()
end
-- The page anybody can read, where boosters aren't allowed too.
do
	ava:SetAttribute("Rush", nil)
	tick(0.5)
	Menus.open("Pets")
	tick(0.4)
	press("Panel/Shade/Window/Head/TabSizes")
	tick(0.3)
	press("Panel/Shade/Window/Body/Blessed")
	tick(0.3)
	local good = true
	for name, chance in Luck.odds("Blessed") do
		good = good and (name == "None" or find("Panel/Shade/Window/Body/" .. name .. "/Odds").Text == Luck.percent(chance))
	end
	check("every size's real chance is in the Pets menu, for everybody", good)
	Panel.close()
	ava:SetAttribute("Rush", true)
end
check("bought on a pretend save, it's in their own", (function()
	local kept = Load.copy(Data.TEMPLATE)
	Bases.keep(kept, B1, "")
	Bases.keep(kept, B1, "")
	return kept.luck.Luck1 == 2 and next(Data.TEMPLATE.luck) == nil
end)())
-- Three into one.
do
	save().pets = { { uid = 90, id = "pup", level = 1 }, { uid = 91, id = "pup", level = 1, size = "Huge" }, { uid = 92, id = "pup", level = 4, size = "Big" }, { uid = 93, id = "lion", level = 1 } }
	save().nextPet = 94
	tick(1)
	ask("fuse", 90)
	tick(0.5)
	local left = nil
	for _, p in save().pets do
		left = if p.id == "pup" then p else left
	end
	check("three fused are one, as big as the biggest of them", #save().pets == 2 and left.size == "Huge" and left.level == 4 and left.finish == "Gold")
end
local bad, which = Play.cut()
check("nothing said was cut off, or too small to read", bad == 0, which)
check("nothing went wrong on the way", next(Play.broken) == nil)
Load.done()
