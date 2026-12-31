-- A week in the lives of robots: the real server, day after day, played by stand-ins for very
-- different people. They leave and come back (so saves, money made while away, the day's goals, seasons
-- and Vespera's hours are the real thing), fight through the real buttons (tests/person.luau), do what
-- there is to do at home, and note everything a person would feel: waits, defeats, new pets, having
-- nothing to buy, having a reason to come back.
-- What happens to them is measured. How much each thing pleases or annoys is a guess (FEEL, below), so
-- this is for finding what's wrong and seeing whether a change helps, not for promising anything.
--   lune run tests/week.luau [seed] [how many: 1 to 8] [days] [who: a number, or several with commas: only them] [a file for the numbers]
local process = require("@lune/process")
local serde = require("@lune/serde")
local fs = require("@lune/fs")
local Load = require("./load")
local Vector3, Instance, CFrame = Load.Vector3, Load.Instance, Load.CFrame
local Workspace = Load.dm:GetService("Workspace")
local Storage = Load.dm:GetService("ReplicatedStorage")
local Config = Load.module("src/shared/Config")
local Seasons = Load.module("src/shared/Seasons")
local Eastern = Load.module("src/shared/Eastern")
local Economy = Load.module("src/shared/Economy")
local Goals = Load.module("src/shared/Goals")
local Pets = Load.module("src/shared/Pets")
local Plot = Load.module("src/shared/Plot")
local Products = Load.module("src/shared/Products")
local Bodies = Load.module("src/server/Services/Bodies")
local Person = require("./person")
local Arena = require("./arena")
local Siege = require("./siege")

local seed, many, days = tonumber(process.args[1] or "1"), tonumber(process.args[2] or "1"), tonumber(process.args[3] or "7")
local only, file = process.args[4] or "0", process.args[5]
local random = Load.Random.new(seed * 977 + 5)

---------------------------------------------------------------------------------------------------
-- The people. `skill`: at the start, and as good as they'll get. `minutes`: how long they'd like to play
-- at a time, and `visits` how often in a day. `patience`: seconds of waiting before it grates. `bored`:
-- how fast the same thing over again wears off. `purse`: Robux they'd be allowed in a week. `style`: how they
-- fight, if not like everybody (tests/person.luau). `gap`: they only turn up every so many days.
---------------------------------------------------------------------------------------------------
local PEOPLE = {
	{ name = "Milo", sort = "nine, on a phone, never read anything", skill = { 0.2, 0.45 }, minutes = 14, visits = 1.4, patience = 12, bored = 1.2, purse = 0, likes = { "ability", "train", "space" } },
	{ name = "Priya", sort = "collects every pet", skill = { 0.4, 0.65 }, minutes = 24, visits = 2, patience = 25, bored = 0.7, purse = 150, likes = { "space", "pet", "train" } },
	{ name = "Dre", sort = "here for the fights", skill = { 0.65, 0.95 }, minutes = 30, visits = 2, patience = 10, bored = 0.9, purse = 0, likes = { "weapon", "train", "ability" } },
	{ name = "Grace", sort = "saves up, plans, plays for hours", skill = { 0.5, 0.75 }, minutes = 50, visits = 2.4, patience = 30, bored = 0.5, purse = 0, likes = { "space", "train", "pet", "weapon" } },
	{ name = "Tomas", sort = "pops in between homework", skill = { 0.35, 0.55 }, minutes = 8, visits = 1.6, patience = 10, bored = 1, purse = 0, likes = { "train", "weapon", "ability" } },
	{ name = "Bea", sort = "wants to look good", skill = { 0.35, 0.6 }, minutes = 18, visits = 1.5, patience = 18, bored = 0.9, purse = 260, likes = { "style", "train", "space" } },
	{ name = "Kai", sort = "has birthday Robux", skill = { 0.45, 0.7 }, minutes = 26, visits = 1.8, patience = 14, bored = 0.9, purse = 1000, likes = { "weapon", "ability", "train" } },
	{ name = "Zed", sort = "has played everything, hard to please", skill = { 0.85, 1 }, minutes = 20, visits = 1.2, patience = 8, bored = 1.6, purse = 0, likes = { "ability", "weapon", "train" } },
	{ name = "Nana", sort = "sixty-six, playing it with the grandchildren, has never held a controller", skill = { 0.05, 0.25 }, minutes = 12, visits = 1, patience = 40, bored = 0.5, purse = 0, likes = { "pet", "space", "train" } },
	{ name = "Vee", sort = "streams it: one long go, and something had better be happening", skill = { 0.6, 0.8 }, minutes = 95, visits = 1, patience = 6, bored = 1.5, purse = 400, likes = { "weapon", "ability", "space" } },
	{ name = "Rex", sort = "only there to spoil it for somebody", skill = { 0.7, 0.9 }, minutes = 20, visits = 1.5, patience = 10, bored = 1, purse = 0, likes = { "weapon", "ability" }, style = "griefer" },
	{ name = "Sol", sort = "four minutes at the bus stop, four times a day", skill = { 0.4, 0.6 }, minutes = 4, visits = 4, patience = 8, bored = 0.9, purse = 0, likes = { "train", "space" } },
	{ name = "Ash", sort = "turns up every third day, and has forgotten how it goes", skill = { 0.35, 0.55 }, minutes = 20, visits = 1, patience = 15, bored = 1, purse = 0, likes = { "train", "weapon" }, gap = 3 },
	{ name = "Ivy", sort = "doesn't like fighting: runs, and never hits anybody", skill = { 0.4, 0.6 }, minutes = 18, visits = 1.5, patience = 20, bored = 0.8, purse = 0, likes = { "pet", "space", "style" }, style = "runner" },
}
if only ~= "0" then
	local list = {}
	for _, k in string.split(only, ",") do
		table.insert(list, PEOPLE[tonumber(k)])
	end
	PEOPLE = list
end

-- How each thing feels, the first time. The same thing again within a few minutes counts for less and less.
local FEEL = {
	won = 5, wonRare = 9, lost = -2, robbed = -4, streak = -3, out = -0.6, hatchNew = 5, hatchOld = 0.8, finish = 6, hatchRare = 9,
	level = 2, bought = 3.5, bigBought = 6, goal = 3, goals = 6, wait = -0.05, away = 3, awayNothing = -1.5, ready = 2, full = -1.5,
	broke = -2, nothing = -5, boss = 9, bossLost = -3, season = 4, gift = 5, star = 15, stuck = -4, more = 3, rank = 5, stamp = 2, page = 9,
}

---------------------------------------------------------------------------------------------------
-- Bodies that walk (tests/arena.luau) in place of ones only Roblox can move
---------------------------------------------------------------------------------------------------
local walkers, byModel, byPlayer = {}, {}, {}
Bodies.bot = function(id, name, parent)
	local model = Instance.new("Model")
	model.Name = name
	for _, part in { "HumanoidRootPart", "Head", "Right Arm" } do
		local p = Instance.new("Part")
		p.Name = part
		p.Parent = model
		model.PrimaryPart = model.PrimaryPart or p
	end
	local h = Instance.new("Humanoid")
	h.RigType = Load.roblox.Enum.HumanoidRigType.R6
	h.Parent = model
	model.Parent = parent
	local b = Arena.body(id, true, Vector3.new())
	b.name = name
	byModel[model.Name] = b
	walkers[id] = b
	return { body = b, model = model }
end
local place = Bodies.place
Bodies.place = function(model, at, look)
	if byModel[model.Name] and model.Parent and model.Parent.Name == "ComputerPlayers" then
		byModel[model.Name].place(at, look)
	else
		place(model, at, look)
		-- (A real player's body is their character. Here the one that walks has to be told, or whoever hops into
		-- a round that's on stands inside whatever is in the very middle until it's over.)
		for player, b in byPlayer do
			if player.Character == model and walkers[b.id] == b then
				b.place(at, look)
			end
		end
	end
end
Bodies.ofPlayer = function(player, onPush, onPlace)
	local id = Bodies.idOf(player)
	local b = Arena.body(id, false, Vector3.new())
	b.name = player.DisplayName
	local push, fling, put = b.push, b.fling, b.place
	b.push = function(dir, far)
		onPush(far)
		push(dir, far)
	end
	b.fling = function(from, to, time)
		onPush((to - from).Magnitude + 10)
		fling(from, to, time)
	end
	b.place = function(at, look)
		onPlace(at)
		put(at, look)
	end
	b.late = function()
		return 0.2
	end
	walkers[id] = b
	byPlayer[player] = b
	return b
end

-- (Two in the morning in New York on the Monday after the game comes out.)
local START = Seasons.utc(2027, 1, 11)
-- (Roblox's clock, which cocoons and calendars go by, isn't the one scripts time things with.)
local function world()
	return Workspace:GetServerTimeNow()
end
Load.clock = START
Load.clock += START - world()
START = Load.clock
Load.module("src/server/Main")
local Bases = Load.module("src/server/Services/Bases")
local Court = Load.module("src/server/Services/Court")
local Round = Load.module("src/server/Services/RoundService")
local Motion = Load.module("src/server/Motion")
local Market = Load.services.MarketplaceService
local state = Storage.Round

local function character(name)
	local m = Instance.new("Model")
	m.Name = name
	for _, spec in { { "HumanoidRootPart", 3 }, { "Head", 4.6 }, { "Right Arm", 3 } } do
		local p = Instance.new("Part")
		p.Name = spec[1]
		p.Size = Vector3.new(2, 2, 1)
		p.CFrame = CFrame.new(0, spec[2], 0)
		p.Parent = m
	end
	local h = Instance.new("Humanoid")
	h.RigType = Load.roblox.Enum.HumanoidRigType.R6
	h.Health = 100
	h.Parent = m
	m.PrimaryPart = m.HumanoidRootPart
	m.Parent = Workspace
	return m
end

---------------------------------------------------------------------------------------------------
-- A robot
---------------------------------------------------------------------------------------------------
local robots = {}
for k, who in PEOPLE do
	if k > many then
		break
	end
	robots[k] = {
		k = k, who = who, id = 700 + k + seed * 100, days = {}, felt = {}, last = {}, times = {}, spent = 0, bought = {},
		rounds = 0, lostInARow = 0, vesperaDay = 0, minutes = 0, first = {},
	}
end
local function note(r, what, times, about)
	-- (Worn off by how often it has happened, and coming back with time.)
	local t = r.times[what] or { n = 0, at = -math.huge }
	r.times[what] = t
	t.n = math.max(0, t.n - (Load.clock - t.at) / 600)
	local worn = if FEEL[what] > 0 then 1 / (1 + t.n * 0.35 * r.who.bored) else 1
	t.n += 1
	t.at = Load.clock
	local felt = FEEL[what] * (times or 1) * worn
	local d = r.today
	d.mood += felt
	d.good += math.max(0, felt)
	d.bad -= math.min(0, felt)
	d.felt[what] = (d.felt[what] or 0) + felt
	d.count[what] = (d.count[what] or 0) + 1
	if about then
		table.insert(d.diary, string.format("%4.1f %s", (Load.clock - r.sessionAt) / 60, about))
	end
	if felt > 1.4 then
		d.dry = math.max(d.dry, Load.clock - r.goodAt)
		r.goodAt = Load.clock
	end
	return felt
end
local function skillOf(r)
	local s = r.who.skill
	return s[2] - (s[2] - s[1]) * math.exp(-r.rounds / 18)
end
local function ask(r, what, about)
	Load.signalOf(Storage.Remotes.Ask, "OnServerEvent"):Fire(r.player, what, about)
end
local function press(r, button)
	Load.signalOf(Storage.Remotes.Press, "OnServerEvent"):Fire(r.player, button)
end
-- Walks to a spot in their base, which takes as long as it takes.
local function stand(r, spot)
	local at = r.plot * spot
	local far = if r.at then (r.at - at).Magnitude else 20
	r.at = at
	r.player.Character:PivotTo(CFrame.new(at + Vector3.new(0, 3, 0)))
	Motion.placed(Bases.peek().homes[r.player].track, at)
	return far / Bases.pace(r.player)
end
local function tellTime(r, where, seconds)
	r.today.time[where] = (r.today.time[where] or 0) + seconds
end

local receipts = 0
local function buy(r, id)
	local item = Products.byId[id]
	if r.spent + item.robux > r.who.purse then
		return false
	end
	receipts += 1
	local got = Market.ProcessReceipt({ PlayerId = r.id, ProductId = item.product, PurchaseId = "w" .. receipts, CurrencySpent = item.robux })
	if not string.find(tostring(got), "Granted") then
		return false
	end
	r.spent += item.robux
	table.insert(r.bought, { id = id, robux = item.robux, day = r.day })
	note(r, "bigBought", 1, "BUYS " .. id .. " for " .. item.robux .. " Robux")
	return true
end

-- What they'd spend money on next, of what they can pay for: their favourite sort first.
local function wish(r)
	local s = r.save()
	local out = {}
	local function add(sort, price, go, about, big)
		table.insert(out, { sort = sort, price = price, go = go, about = about, big = big })
	end
	for _, at in Plot.Stations do
		local level = s.levels[at.kind]
		local price = Economy.trainPrice(level)
		if price then
			add("train", price, function()
				r.busyTo += stand(r, at.at + Vector3.new(4, 0, 0)) + Config.Economy.trainTime
				ask(r, "train", at.kind)
			end, at.kind .. " " .. level + 1)
		end
	end
	for name, w in Config.Weapons do
		if not s.weapons[name] and not w.premium then
			add("weapon", w.price, function()
				ask(r, "weapon", name)
			end, w.name, true)
		end
	end
	for name, a in Config.Abilities do
		if not s.abilities[name] and not a.premium then
			add("ability", a.price, function()
				ask(r, "ability", { name = name })
				if not table.find(s.slots, name) then
					-- (The newest goes in place of the cheapest of the four.)
					local least = 1
					for k, had in s.slots do
						if Config.Abilities[had].order < Config.Abilities[s.slots[least]].order then
							least = k
						end
					end
					ask(r, "ability", { name = name, slot = least })
				end
			end, a.name, true)
		end
	end
	local space = Economy.spacePrice(s.spaces)
	if space and #s.pets >= s.spaces then
		add("space", space, function()
			ask(r, "space")
		end, "stand " .. s.spaces + 1)
	end
	for _, pet in Economy.shown(s.pets, s.spaces) do
		local price = Economy.petPrice(pet)
		if price then
			add("pet", price, function()
				ask(r, "upgradePet", pet.uid)
			end, pet.id .. " to level " .. pet.level + 1)
		end
	end
	for name, style in Config.Styles do
		if not s.styles[name] and (style.price or 0) > 0 and not style.premium then
			add("style", style.price, function()
				ask(r, "style", name)
			end, name, true)
		end
	end
	local all, most = Economy.trained(s.levels, s.stars)
	local star = Economy.starPrice(s.stars)
	if all >= most and star then
		add("star", star, function()
			ask(r, "evolve")
		end, "star " .. s.stars + 1, true)
	end
	return out
end

-- When each thing first happened to them: which day, and after how many minutes of playing.
local function first(r, what)
	if not r.first[what] then
		r.first[what] = { day = r.day, minutes = r.minutes + (Load.clock - r.sessionAt) / 60 }
	end
end

-- One thing at home. True if there was something to do.
local function home(r)
	local s = r.save()
	local now = Load.clock
	-- A cocoon that's ready.
	for _, h in s.hatching do
		if h.opens <= world() then
			local before, rarity = #s.pets, h.rarity
			local walk = stand(r, Plot.Nests[h.nest] + Vector3.new(-7, 0, 0))
			local found = table.clone(s.found)
			ask(r, "open", h.nest)
			local pet = s.pets[#s.pets]
			if #s.pets > before then
				r.today.hatched += 1
				r.busyTo = now + walk + 5.5
				local new = not found[pet.id]
				local order = Config.Rarities[rarity].order
				first(r, "hatch")
				note(r, if new then "hatchNew" else "hatchOld", if new then 1 + order * 0.2 else 1, if new then "hatches a " .. pet.id .. " (" .. rarity .. "), a new one" else nil)
				if order >= 4 then
					note(r, "hatchRare")
				end
				if pet.finish then
					note(r, "finish", 1, "...and it's " .. pet.finish)
				end
				return true
			elseif #s.pets >= Config.Economy.petsMost then
				-- (No room: sells the plainest dozen.)
				note(r, "stuck", 1, "no room for another pet: has to sell some")
				for _ = 1, 12 do
					local list = Economy.sorted(s.pets)
					ask(r, "sellPet", list[#list].uid)
					Load.clock += 0.2
				end
				r.busyTo = now + 14
				return true
			end
		end
	end
	-- The pad.
	local income = Bases.earns(r.player)
	if s.pad >= math.max(20, income * 20, s.money * 0.03) then
		local much = s.pad
		r.busyTo = now + stand(r, Plot.Pad) + 1
		r.collected = much
		return true
	end
	-- Three alike.
	for _, pet in s.pets do
		if #Economy.twins(s.pets, pet) >= Config.Fuse - 1 and Economy.finer(pet.finish) then
			ask(r, "fuse", pet.uid)
			r.busyTo = now + 4
			note(r, "finish", 0.6)
			r.today.fused += 1
			return true
		end
	end
	-- Shopping: the favourite thing they can pay for. Not too long at a time.
	if r.shopped < 7 then
		local best, bestAt = nil, math.huge
		for _, w in wish(r) do
			local rank = table.find(r.who.likes, w.sort) or 5
			if w.price <= s.money - Config.Economy.ride and (w.sort ~= "pet" or w.price < s.money * 0.4) and (w.sort ~= "style" or rank < 5 or w.price < s.money * 0.1) then
				-- (Something new beats one more of the same; so does what they like, and what's cheap.)
				local at = rank * 0.3 + w.price / (s.money + 1) - (if w.big then 0.7 else 0) + (if w.sort == "star" then -20 else 0)
				if at < bestAt then
					best, bestAt = w, at
				end
			end
		end
		if best then
			local had = s.money
			r.busyTo = now + 3
			best.go()
			if s.money < had then
				r.shopped += 1
				r.today.bought += 1
				r.today.spent += best.price
				r.today.sorts[best.sort] = (r.today.sorts[best.sort] or 0) + best.price
				r.boughtAt = now
				if best.big then
					first(r, best.about)
				end
				note(r, if best.sort == "star" then "star" elseif best.big then "bought" else "level", 1, if best.big then "buys " .. best.about .. " (" .. best.price .. ")" else nil)
				return true
			end
			r.shopped = 9
		end
	end
	return false
end

-- Robux, if they've any: what they'd want at that moment.
local function tempted(r)
	local s = r.save()
	local d = r.today
	local wait = Economy.longest(s.hatching, world())
	if #s.hatching > 0 and wait >= Config.Rush.least then
		d.tempt.Hatch = (d.tempt.Hatch or 0) + 1
	end
	if r.who.purse <= 0 or r.rounds < 4 then
		return false
	end
	local sort = r.who.likes[1]
	if sort == "weapon" and not s.weapons.Moon and buy(r, "Moon") then
		ask(r, "weapon", "Moon")
		r.moonAt = r.rounds
	elseif sort == "style" and not r.tried and r.rounds > 8 then
		r.tried = true
		if not buy(r, "Season") then
			buy(r, "Emerald")
		end
	elseif sort == "space" and #s.hatching >= 4 and wait > 200 and random:NextNumber() < 0.25 and buy(r, "Hatch") then
		ask(r, "rush")
		return true
	end
	return false
end

---------------------------------------------------------------------------------------------------
-- Coming and going
---------------------------------------------------------------------------------------------------
local function arrive(r)
	local p = Instance.new("Player")
	p.Name, p.UserId, p.DisplayName = r.who.name, r.id, r.who.name
	p.Character = character(p.Name)
	r.player, r.at = p, nil
	table.insert(Load.players, p)
	local before = Load.saves["p" .. r.id] or Load.saves[tostring(r.id)]
	for key, save in Load.saves do
		if string.find(key, tostring(r.id), 1, true) then
			before = save
		end
	end
	local money, pad = if before then before.money else 0, if before then before.pad else 0
	Load.joined:Fire(p)
	local home_ = Bases.peek().homes[p]
	assert(home_, "no base")
	r.plot = home_.frame
	r.save = function()
		return Bases.saveOf(p)
	end
	r.sessionAt, r.goodAt, r.busyTo, r.shopped, r.boughtAt = Load.clock, Load.clock, Load.clock + 3, 0, Load.clock
	local s = r.save()
	r.earned = s.earned
	r.today.sessions += 1
	if before then
		local made = s.pad - pad
		local income = Bases.earns(p)
		local ready = 0
		for _, h in s.hatching do
			ready += if h.opens <= world() then 1 else 0
		end
		-- (Worth coming back to, if it buys something.)
		local cheapest = math.huge
		for _, w in wish(r) do
			cheapest = math.min(cheapest, w.price)
		end
		table.insert(r.today.back, { away = made, minutes = if income > 0 then made / income / 60 else 0, ready = ready, buys = made + s.money >= cheapest })
		r.today.from.away = (r.today.from.away or 0) + made
		note(r, if made + s.money >= cheapest and made > 1 then "away" else "awayNothing", 1, string.format("back: %d made while away (%.0f minutes' worth), %d cocoons ready", made, if income > 0 then made / income / 60 else 0, ready))
		if ready > 0 then
			note(r, "ready", math.min(2, ready / 2))
		end
	end
end

local function leave(r, why)
	local s = r.save()
	local d = r.today
	d.minutes += (Load.clock - r.sessionAt) / 60
	r.minutes += (Load.clock - r.sessionAt) / 60
	d.earned += s.earned - r.earned
	d.dry = math.max(d.dry, Load.clock - r.goodAt)
	d.why[why] = (d.why[why] or 0) + 1
	table.insert(d.diary, string.format("%4.1f leaves: %s", (Load.clock - r.sessionAt) / 60, why))
	-- What there is to come back for.
	local left, soon, cheapest = 0, 0, math.huge
	for _, w in wish(r) do
		left += 1
		cheapest = math.min(cheapest, w.price)
		soon += if w.big and w.price < s.money + Bases.earns(r.player) * 1800 then 1 else 0
	end
	d.left, d.income, d.money, d.pets, d.found, d.stars, d.skill = left, Bases.earns(r.player), s.money, #s.pets, 0, s.stars, s.skill
	for _ in s.found do
		d.found += 1
	end
	d.hatching = #s.hatching + #s.queue
	d.trained = 0
	for _, level in s.levels do
		d.trained += level
	end
	d.abilities, d.weapons = 0, 0
	for name in s.abilities do
		d.abilities += if Config.Abilities[name].premium then 0 else 1
	end
	for name in s.weapons do
		d.weapons += if Config.Weapons[name].premium then 0 else 1
	end
	local p = r.player
	table.remove(Load.players, table.find(Load.players, p))
	Load.left:Fire(p)
	p.Character:Destroy()
	walkers[Bodies.idOf(p)] = nil
	r.player, r.person = nil, nil
end

---------------------------------------------------------------------------------------------------
-- A round, from the inside
---------------------------------------------------------------------------------------------------
local function roundOver(r)
	local peek = Round.peek()
	local m, id = peek.match, Bodies.idOf(r.player)
	if not m or not r.inRound then
		return
	end
	r.inRound = false
	r.rounds += 1
	local d = r.today
	d.rounds += 1
	local won, best = 0, nil
	for object, who in m.report.won do
		if who == id then
			won += 1
			local rarity = m.things[object].rarity
			if not best or Config.Rarities[rarity].order > Config.Rarities[best].order then
				best = rarity
			end
		end
	end
	local late = false
	for object, who in m.report.atTen do
		late = late or (who == id and m.report.won[object] ~= id)
	end
	local did = m.report.did[id] or { hits = 0, outs = 0, grabs = 0, swings = 0 }
	d.held += m.report.held[id] or 0
	d.swings += did.swings
	d.hits += did.hits
	local outs = m.report.outs[id] or 0
	d.outs += outs
	d.kos += did.outs
	if won > 0 then
		d.won += 1
		first(r, "win")
		r.lostInARow = 0
		note(r, "won", 1, "wins " .. (if won > 1 then won .. " cocoons, the best " else "a ") .. best)
		if Config.Rarities[best].order >= 3 then
			note(r, "wonRare")
		end
	else
		r.lostInARow += 1
		d.lostMost = math.max(d.lostMost, r.lostInARow)
		if late then
			d.late += 1
			note(r, "robbed", 1, "loses it in the last ten seconds")
		else
			note(r, "lost")
		end
		if r.lostInARow >= 3 then
			note(r, "streak", 1, r.lostInARow .. " lost in a row")
		end
	end
	if outs > 0 then
		note(r, "out", outs)
	end
	if r.moonAt then
		d.moon = d.moon or { rounds = 0, won = 0 }
		d.moon.rounds += 1
		d.moon.won += math.min(1, won)
	end
end

local shown = {}
local function heard()
	for _, x in Load.sent do
		if x.name == "Show" and type(x.to) ~= "string" then
			for _, r in robots do
				if r.player and x.to == r.player then
					local about = x.args[1]
					local kind = about.kind
					shown[kind] = (shown[kind] or 0) + 1
					if kind == "goal" then
						r.today.goals += 1
						r.today.from.goals = (r.today.from.goals or 0) + about.amount
						note(r, "goal", 1, "goal done: " .. about.goal .. " (" .. about.amount .. ")")
					elseif kind == "goals" then
						r.today.allGoals = true
						note(r, "goals", 1, "all three goals: a " .. about.cocoon .. " cocoon")
					elseif kind == "more" then
						r.today.extra = (r.today.extra or 0) + 1
						r.today.from.goals = (r.today.from.goals or 0) + about.amount
						note(r, "more", if about.cocoon then 2 else 1, "extra goal: " .. about.line .. " (" .. about.amount .. ")" .. (if about.cocoon then " and a " .. about.cocoon .. " cocoon" else ""))
					elseif kind == "mastery" then
						first(r, about.weapon .. " rank " .. about.rank)
						note(r, "rank", 1, "rank " .. about.rank .. " with the " .. about.weapon)
					elseif kind == "stamp" then
						first(r, about.finish .. " " .. about.id)
						note(r, "stamp", 1, "a " .. about.finish .. " " .. about.id .. " for the book")
						if about.page then
							note(r, "page", 1, "every " .. about.page .. " pet " .. about.finish)
						end
					elseif kind == "gift" then
						note(r, "gift", if about.tough then 0.7 else 1, if about.tough then "Orin's cocoon, for " .. about.tough .. " lost in a row" else "Orin's cocoon, for a first defeat")
					elseif kind == "season" then
						note(r, "season", 1, "season: " .. tostring(about and about.what))
					elseif kind == "present" then
						r.today.present = true
						note(r, "gift", 1, "day " .. about.n .. " present: " .. (about.cocoon or about.money))
					end
				end
			end
		end
	end
	table.clear(Load.sent)
end

---------------------------------------------------------------------------------------------------
-- Every tenth of a second
---------------------------------------------------------------------------------------------------
local lastPhase = "Idle"
local function here()
	local n = 0
	for _, r in robots do
		n += if r.player then 1 else 0
	end
	return n
end
local function think(r)
	local now = Load.clock
	local p = r.player
	local where = p:GetAttribute("Place")
	local peek = Round.peek()
	local s = r.save()
	local d = r.today
	local played = (now - r.sessionAt) / 60
	if where == "arena" then
		local id = Bodies.idOf(p)
		if peek.phase == "Fight" and peek.riders[id] and peek.match then
			tellTime(r, "fight", 0.1)
			if not r.inRound then
				r.inRound = true
				-- (Somebody who's after one person picks the youngest there is.)
				local mark, least = nil, math.huge
				for _, other in if r.who.style == "griefer" then robots else {} do
					local them = other ~= r and other.player and Bodies.idOf(other.player)
					if them and peek.riders[them] and other.who.skill[1] < least then
						mark, least = them, other.who.skill[1]
					end
				end
				r.person = Person.new(id, skillOf(r), seed * 31 + r.rounds * 7 + r.k, r.who.style, mark)
			end
			local m = peek.match
			local proxy = setmetatable({ press = function(_, _, button)
				press(r, button)
			end }, { __index = m })
			r.person.drive(proxy, nil, now, peek.endsAt - now)
			r.waiting = 0
		elseif peek.phase == "Results" then
			tellTime(r, "results", 0.1)
			if peek.riders[id] and not r.chose and peek.endsAt - now < 6 then
				-- Another go, or home? Home if there's something to do there.
				r.chose = true
				local ready, free = false, #s.hatching < Config.Economy.nests
				for _, h in s.hatching do
					ready = ready or h.opens - world() < 10
				end
				local can = false
				for _, w in wish(r) do
					can = can or (w.sort ~= "pet" and w.price <= s.money + s.pad)
				end
				if played >= r.goal or d.mood < r.floor then
					r.ending = if played >= r.goal then "time's up" else "fed up"
				elseif not (ready or can or #s.pets == 0) or (r.k + r.rounds) % 3 == 0 and not ready and not free then
					ask(r, "again")
				end
			end
		else
			-- (Watching a round there was no place in, or waiting for one to begin.)
			tellTime(r, if peek.phase == "Fight" then "watching" else "waiting", 0.1)
			r.waiting = (r.waiting or 0) + 0.1
			d.waitMost = math.max(d.waitMost, r.waiting)
			if r.waiting > r.who.patience then
				r.grate = (r.grate or 0) + 0.1
				if r.grate >= 5 then
					r.grate = 0
					note(r, "wait", 5)
				end
				if peek.phase == "Break" and not p:GetAttribute("Voted") then
					press(r, "start")
				end
			end
			if r.waiting > 100 then
				note(r, "stuck", 1, "waited over a minute and a half")
				ask(r, "home")
				r.waiting = 0
			end
		end
		return
	end
	r.waiting = 0
	if where ~= "home" or now < r.busyTo then
		tellTime(r, if where == "domain" then "boss" else "home", 0.1)
		return
	end
	tellTime(r, "home", 0.1)
	if r.collected then
		r.collected = nil
	end
	if home(r) then
		return
	end
	-- Nothing left to do here.
	if r.ending or played >= r.goal or d.mood < r.floor then
		leave(r, r.ending or (if played >= r.goal then "time's up" else "fed up"))
		return
	end
	if r.shopped == 0 and r.rounds > 3 then
		-- (Home, and not one thing to spend it on.)
		local income = Bases.earns(p)
		local cheapest = math.huge
		for _, w in wish(r) do
			cheapest = math.min(cheapest, w.price)
		end
		if cheapest == math.huge then
			note(r, "nothing", 1, "has bought everything there is")
		elseif cheapest > s.money + income * 600 then
			d.broke += 1
			note(r, "broke", 0.5)
		end
	end
	if #s.queue >= 6 then
		note(r, "full", 0.5)
		d.queued = math.max(d.queued, #s.queue)
	end
	if tempted(r) then
		return
	end
	-- Vespera, once a day, for those who know how to hold a bat.
	local w = Eastern.window(world())
	if w.open and r.vesperaDay ~= w.day and r.rounds >= 8 and s.money >= 1500 and here() > 0 then
		r.vesperaDay = w.day
		s.money -= Config.Vespera.cost
		local group = math.min(4, math.max(1, here() // 2))
		local out = Siege.run({ seed = seed * 100 + r.rounds, n = group, skill = skillOf(r), weapon = s.weapon, power = s.levels.power, speed = s.levels.speed })
		p:SetAttribute("Place", "domain")
		local took = out.time
		r.busyTo = now + took + 45
		r.fought = { won = out.won, took = took }
		table.insert(d.boss, { won = out.won, took = took, n = group })
		r.backAt = r.busyTo
		return
	end
	r.shopped, r.chose = 0, false
	r.busyTo = now + 2
	ask(r, "ride")
end

local function tick()
	Load.clock += 0.1
	for _, b in walkers do
		b.step(0.05)
		b.step(0.05)
	end
	for _, r in robots do
		if r.player then
			if r.backAt and Load.clock >= r.backAt then
				r.backAt = nil
				Bases.arrive(r.player)
				if r.fought.won then
					local got = Court.reward(r.player, r.fought.took)
					r.today.from.boss = (r.today.from.boss or 0) + got.money
					first(r, "Vespera")
					note(r, "boss", 1, string.format("beats Vespera in %d s", r.fought.took))
				else
					note(r, "bossLost", 1, "loses to Vespera")
				end
			end
			think(r)
		end
	end
	Load.heartbeat:Fire(0.1)
	Load.catchUp()
	local phase = Round.peek().phase
	if phase ~= lastPhase then
		if phase == "Results" then
			for _, r in robots do
				if r.player then
					r.chose = false
					roundOver(r)
				end
			end
		elseif phase == "Look" or phase == "Break" then
			for id in walkers do
				if string.sub(id, 1, 3) == "bot" and phase == "Break" then
					walkers[id] = nil
				end
			end
		end
		lastPhase = phase
	end
	heard()
end

---------------------------------------------------------------------------------------------------
-- The week
---------------------------------------------------------------------------------------------------
local began = os.clock()
for day = 1, days do
	local midnight = START + (day - 1) * 86400
	local plan = {}
	for k, r in robots do
		r.day = day
		r.today = {
			day = day, mood = 0, good = 0, bad = 0, felt = {}, count = {}, diary = {}, time = {}, rounds = 0, won = 0, held = 0, outs = 0, kos = 0, late = 0, lostMost = 0, swings = 0, hits = 0,
			hatched = 0, fused = 0, bought = 0, spent = 0, goals = 0, allGoals = false, sessions = 0, minutes = 0, dry = 0, broke = 0, queued = 0, waitMost = 0, earned = 0, from = {}, sorts = {}, back = {}, why = {}, boss = {}, tempt = {},
		}
		r.days[day] = r.today
		-- When they turn up: together after school, and some again in the evening.
		local visits = math.floor(r.who.visits + random:NextNumber())
		for v = 1, if (day - 1) % (r.who.gap or 1) == 0 then math.max(1, visits) else 0 do
			table.insert(plan, { r = r, at = midnight + 20.5 * 3600 + (v - 1) * 7200 + (if many > 1 then random:NextNumber(0, 420) else 0) })
		end
	end
	table.sort(plan, function(a, b)
		return a.at < b.at
	end)
	while #plan > 0 or here() > 0 do
		if here() == 0 and plan[1] and plan[1].at > Load.clock + 1 then
			-- (Nobody about: on to when somebody is.)
			tick()
			Load.clock = math.max(Load.clock, plan[1].at)
		end
		while plan[1] and plan[1].at <= Load.clock do
			local r = table.remove(plan, 1).r
			if not r.player then
				r.goal = r.who.minutes * random:NextNumber(0.75, 1.25)
				r.ending, r.chose, r.inRound, r.backAt = nil, false, false, nil
				r.floor = r.today.mood - 9
				arrive(r)
			end
		end
		tick()
	end
end

local steady = Load.module("src/shared/Steady")
if file then
	local out = {}
	for _, r in robots do
		table.insert(out, { name = r.who.name, seed = seed, many = many, purse = r.who.purse, spent = r.spent, bought = r.bought, days = r.days, rounds = r.rounds, minutes = r.minutes, first = r.first, trouble = steady.trouble })
	end
	-- (What the big things cost, cheapest first, for whoever adds it all up.)
	local prices = { abilities = {}, weapons = {}, star = Config.Stars.price, times = Config.Stars.times, stars = Config.Stars.most }
	for name, list in { abilities = Config.Abilities, weapons = Config.Weapons } do
		for _, x in list do
			if x.price > 0 then
				table.insert(prices[name], x.price)
			end
		end
		table.sort(prices[name])
	end
	for _, r in out do
		r.prices = prices
	end
	fs.writeFile(file, serde.encode("json", out))
end
local sold = { abilities = 0, weapons = 0 }
for name, list in { abilities = Config.Abilities, weapons = Config.Weapons } do
	for _, x in list do
		sold[name] += if x.premium then 0 else 1
	end
end
for _, r in robots do
	print(string.format("\n%s (%s)", r.who.name, r.who.sort))
	for _, d in r.days do
		local function share(what)
			return (d.time[what] or 0) / math.max(1, d.minutes * 60) * 100
		end
		print(string.format("  day %d: %2.0f min in %d visits, mood %+5.1f (%.0f good, %.0f bad). %d rounds, %d won, held %.0f s, out %d, %d lost at the death, %d losses running. Time: fights %.0f%%, home %.0f%%, results %.0f%%, waiting %.0f%% (longest %.0f s), boss %.0f%%",
			d.day, d.minutes, d.sessions, d.mood, d.good, d.bad, d.rounds, d.won, d.held / math.max(1, d.rounds), d.outs, d.late, d.lostMost, share("fight"), share("home"), share("results"), share("waiting"), d.waitMost, share("boss")))
		print(string.format("         opened %d, fused %d, bought %d (%d spent), goals %d of 3%s; income %.1f/s, money %d, %d pets, %d kinds, training %d, abilities %d/%d, weapons %d/%d, stars %d, %d things left to buy; %.1f min the longest without anything good; line of %d",
			d.hatched, d.fused, d.bought, d.spent, d.goals, if d.allGoals then ", all" else "", d.income or 0, d.money or 0, d.pets or 0, d.found or 0, d.trained or 0, d.abilities or 0, sold.abilities, d.weapons or 0, sold.weapons, d.stars or 0, d.left or 0, d.dry / 60, d.queued))
	end
	if many == 1 then
		for _, d in r.days do
			print("  -- day " .. d.day)
			for _, line in d.diary do
				print("     " .. line)
			end
		end
	end
	local when = {}
	for what, x in r.first do
		table.insert(when, { x.minutes, string.format("%s day %d (%.0f min)", what, x.day, x.minutes) })
	end
	table.sort(when, function(a, b)
		return a[1] < b[1]
	end)
	for k, x in when do
		when[k] = x[2]
	end
	print("  first: " .. table.concat(when, ", "))
	if r.spent > 0 then
		local list = {}
		for _, b in r.bought do
			table.insert(list, b.id .. " on day " .. b.day)
		end
		print(string.format("  spent %d Robux: %s", r.spent, table.concat(list, ", ")))
	end
end
print(string.format("\n%.0f s to play it; %d errors behind the scenes", os.clock() - began, steady.trouble))
if steady.trouble > 0 then
	for k = 1, math.min(6, #Load.printed) do
		print(Load.printed[#Load.printed - k + 1])
	end
end
