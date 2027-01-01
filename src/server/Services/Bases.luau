--!strict
-- Each player's base and everything that happens there: pets earning, cocoons opening, training,
-- shopping. The server does every sum; a screen only asks.
--
-- What everyone can see of a base is kept in attributes on ReplicatedStorage.Homes.Home1 to 8 (who
-- owns it, which pets are out, what's in the nests); its owner is sent the rest (Net "You").

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local First = require(ReplicatedStorage.Shared.First)
local Net = require(ReplicatedStorage.Shared.Net)
local Ideas = require(ReplicatedStorage.Shared.Ideas)
local Luck = require(ReplicatedStorage.Shared.Luck)
local Mind = require(ReplicatedStorage.Shared.Mind)
local OrinBook = require(ReplicatedStorage.Shared.OrinBook)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Plot = require(ReplicatedStorage.Shared.Plot)
local Products = require(ReplicatedStorage.Shared.Products)
local Short = require(ReplicatedStorage.Shared.Short)
local Stats = require(ReplicatedStorage.Shared.Stats)
local Steady = require(ReplicatedStorage.Shared.Steady)
local Try = require(ReplicatedStorage.Shared.Try)
local Guard = require(script.Parent.Parent.Guard)
local Motion = require(script.Parent.Parent.Motion)
local Bodies = require(script.Parent.Bodies)
local Data = require(script.Parent.Data)
local Numbers = require(script.Parent.Numbers)

local E = Config.Economy
local Bases = {}

type Home = {
	player: Player,
	k: number,
	frame: CFrame,
	save: Data.Save,
	dirty: boolean, -- something its owner should be told
	only: boolean, -- ...but only about money (which changes all the time)
	track: Motion.Track, -- how they've been moving round the island
	seen: boolean, -- something everyone can see has changed
	training: { kind: string, ends: number }?,
	slump: number, -- rounds played in a row since they last won
	asks: { left: number, at: number },
	phone: { game: string, from: number, cuddled: number }, -- what they're playing on it, since when; and when a pet last loved it
	saidAt: number,
	padAt: number, -- the pad can pay out again
	paidAt: number, -- when it last did
	boost: number, -- how much more their pets earn, for friends being here
	frozen: boolean,
	landed: boolean, -- their screen has the island, so there's a floor under them
	came: number, -- held still by the owner
	stepAt: number, -- when they got to the step of their first few minutes that they're on
	backAt: number, -- when they can next be taken straight back to their base
	free: boolean, -- the owner of the game, using their powers: nobody checks how they move
}

local homes: { [Player]: Home } = {}
local places: { [number]: Player } = {} -- whose base each one is
local random = Random.new()
local models: Instance? = nil

local shelf = Instance.new("Folder")
shelf.Name = "Homes"
for k = 1, Plot.COUNT do
	local f = Instance.new("Folder")
	f.Name = "Home" .. k
	f.Parent = shelf
end
shelf.Parent = ReplicatedStorage

-- Set by Main: what the elevator does.
Bases.onClosed = function(_player: Player): number -- they're leaving the game: what they're owed
	return 0
end
Bases.onRide = function(_player: Player) end
Bases.onHome = function(_player: Player) end
Bases.onAgain = function(_player: Player) end
Bases.onOpened = function(_player: Player) end -- (set by Services/Shop) their save is open
Bases.onLeft = function(_player: Player, _save: Data.Save, _seconds: number) end -- (set by Services/Track) ...and how long they were here
Bases.onGone = function(_player: Player, _save: Data.Save) end -- (set by Services/Remind) they've left, and here's what they left with
Bases.onSpent = function(_player: Player, _price: number, _on: string, _what: string, _left: number) end -- (set by Services/Track) they've paid for something
Bases.onHatch = function(_player: Player) end -- (set by Services/Daily) they've opened a cocoon
Bases.times = 1 -- the owner can have every pet earn more for a while
Bases.luck = 1 -- ...or golden and starlit ones turn up more
Bases.quick = 1 -- ...or everybody on the island go faster (Services/Pokes)
-- What else can be asked for (Services/Codes, Owner, Shop add to it). The same limits as the rest.
Bases.more = {} :: { [string]: (player: Player, about: unknown) -> () }
Bases.leaving = function(_player: Player): boolean -- the elevator doors are shutting on them
	return false
end

local function clock(): number
	return Workspace:GetServerTimeNow()
end

local function show(player: Player, kind: string, about: { [string]: any }?)
	local e: { [string]: any } = if about then about else {}
	e.kind = kind
	Net.event("Show"):FireClient(player, e)
end
Bases.show = show

local function word(base: Instance?, board: string, name: string, text: string)
	local part = base and base:FindFirstChild(board, true)
	local label = part and part:FindFirstChild(name, true)
	if label and label:IsA("TextLabel") and label.Text ~= text then
		label.Text = text
	end
end

local function modelOf(k: number): Instance?
	return models and models:FindFirstChild("Base" .. k)
end

local function signs(home: Home)
	local base = modelOf(home.k)
	word(base, "Owner", "Name", home.player.DisplayName .. "'s Base")
	word(base, "Owner", "Money", Short.money(home.save.money) .. (if home.save.stars > 0 then "   Star " .. home.save.stars else ""))
	for n, s in Plot.Stations do
		local station = base and base:FindFirstChild("Station" .. n)
		word(station, "Board", "Level", "Level " .. (home.save.levels :: any)[s.kind])
	end
end

-- Something for everyone on the server to see.
local function news(about: { [string]: any })
	Net.event("News"):FireAllClients(about)
end
Bases.news = news

-- What everyone sees: which pets are out and what's in the nests.
local function publish(home: Home)
	local f = shelf:FindFirstChild("Home" .. home.k)
	if not f then
		return
	end
	local pets, nests = {}, {}
	for _, pet in Economy.shown(home.save.pets, home.save.spaces) do
		table.insert(pets, pet.uid .. ":" .. pet.id .. ":" .. pet.level .. ":" .. (Pets.coat(pet) or "") .. ":" .. (pet.no or ""))
	end
	local buddy = Economy.buddy(home.save.pets, home.save.buddy)
	home.player:SetAttribute("Buddy", if buddy then buddy.id .. ":" .. (Pets.coat(buddy) or "") .. ":" .. buddy.uid else nil)
	for _, h in home.save.hatching do
		table.insert(nests, h.nest .. ":" .. h.rarity .. ":" .. math.floor(h.opens * 10) / 10 .. ":" .. h.of)
	end
	f:SetAttribute("Owner", home.player.UserId)
	f:SetAttribute("OwnerName", home.player.DisplayName)
	f:SetAttribute("Pets", table.concat(pets, ","))
	f:SetAttribute("Nests", table.concat(nests, ","))
	f:SetAttribute("Spaces", home.save.spaces)
	signs(home)
end

-- What their pets earn a second, just now.
local function earns(home: Home): number
	return Economy.income(home.save.pets, home.save.spaces, Economy.lift(home.save)) * home.boost * Bases.times
end

-- (Money changes many times a minute: then only the money is sent, not everything they own.)
local function tell(home: Home)
	local s = home.save
	local income = earns(home)
	local part = home.only
	home.only = true
	local all: any = nil
	if not part then
		-- (All of their own save but what's between the game and itself.)
		all = table.clone(s)
		for _, name in Data.PRIVATE do
			all[name] = nil
		end
	end
	Net.event("You"):FireClient(home.player, {
		base = home.k,
		at = clock(),
		income = income,
		padMost = Economy.padMost(income),
		save = if part then { money = s.money, earned = s.earned, pad = s.pad } else all,
		boost = home.boost,
		part = part,
	})
end

local function changed(home: Home, seen: boolean?)
	home.dirty, home.only = true, false
	home.seen = home.seen or seen == true
end

function Bases.saveOf(player: Player): Data.Save?
	local home = homes[player]
	return if home then home.save else nil
end

-- Roblox's own player list shows cocoons won, all told.
local function tally(player: Player, save: Data.Save)
	local stats = player:FindFirstChild("leaderstats")
	local won = stats and stats:FindFirstChild("Won")
	if won and won:IsA("IntValue") then
		won.Value = save.won
	end
	player:SetAttribute("Stars", if save.stars > 0 then save.stars else nil)
end

-- They've picked this one out of all they have: that's the sort they like (Shared/Mind). It's only for which pet
-- Orin mentions. What comes out of a cocoon has never heard of it.
local function fond(home: Home, pet: Economy.Owned?)
	local kin = if pet then Pets.kin[pet.id] else nil
	if kin then
		Mind.fond(home.save.mind, kin)
	end
end

-- And everybody's phone shows who has the best of its games here.
local function bests(home: Home)
	for name in Config.Phone.games do
		local n = (home.save.phone :: any)[name]
		home.player:SetAttribute("Best_" .. name, if n > 0 then n else nil)
	end
end

local function give(home: Home, amount: number)
	home.save.money = math.min(E.moneyMost, home.save.money + amount)
	home.dirty = true
	signs(home)
end

function Bases.pay(player: Player, amount: number)
	local home = homes[player]
	if home and amount > 0 then
		home.save.earned += amount
		give(home, amount)
	end
end

-- Their own money back (it was never earned twice).
function Bases.refund(player: Player, amount: number)
	local home = homes[player]
	if home and amount > 0 then
		give(home, amount)
	end
end

-- Takes the money, or says there isn't enough. What it's for ("Weapon", "Trout") is only for counting.
-- (What they put their money into says something about what they like.)
local SPENT: { [string]: string } = { Training = "train", ["Pet level"] = "pets", Stand = "pets", Star = "pets", Weapon = "weapon", Ability = "ability", Style = "style" }
local function spend(home: Home, price: number, on: string, what: string?): boolean
	if home.save.money < price then
		show(home.player, "poor", { price = price, short = price - home.save.money })
		return false
	end
	home.save.money -= price
	if SPENT[on] then
		Mind.see(home.save.mind, SPENT[on])
	end
	changed(home, true)
	Bases.onSpent(home.player, price, on, what or on, home.save.money)
	return true
end

---------------------------------------------------------------------------------------------------
-- Cocoons and pets
---------------------------------------------------------------------------------------------------
local function fill(home: Home)
	local s = home.save
	while #s.queue > 0 and #s.hatching < E.nests do
		local used: { [number]: boolean } = {}
		for _, h in s.hatching do
			used[h.nest] = true
		end
		local rarity = table.remove(s.queue, 1) :: string
		for n = 1, E.nests do
			if not used[n] then
				local of = Config.Rarities[rarity].open
				table.insert(s.hatching, { nest = n, rarity = rarity, opens = clock() + of, of = of })
				break
			end
		end
		changed(home, true)
	end
end

-- Everything in their nests is ready to open, there and then (Config.First.ripe).
function Bases.ripen(player: Player)
	local home = homes[player]
	if home and #home.save.hatching > 0 then
		local now = clock()
		for _, h in home.save.hatching do
			h.opens = math.min(h.opens, now)
		end
		changed(home, true)
	end
end

-- A cocoon won: straight into a free nest, or next in line for one. `sure`: they've been told it's
-- theirs, so it's kept however long the line is.
function Bases.give(player: Player, rarity: string, sure: boolean?)
	local home = homes[player]
	if not home then
		return
	end
	local s = home.save
	-- (A full line turns away the ordinary ones, for money. A rare one is always kept.)
	if #s.queue >= E.waiting and Config.Rarities[rarity].show < 2 and not sure then
		local amount = math.ceil(Config.Rarities[rarity].income * E.petSell)
		Bases.pay(player, amount)
		show(player, "crowded", { cocoon = rarity, amount = amount })
		return
	end
	table.insert(s.queue, rarity)
	fill(home)
	changed(home, true)
end

-- A round played, and nothing won. (`tried`: swings and grabs. Standing about doesn't count.)
function Bases.lost(player: Player, tried: number)
	local home = homes[player]
	if home and tried >= E.tried then
		home.slump += 1
	end
end

-- How much help they should have with the next round: none, till they've lost a couple running. (One, for
-- somebody who has never won.)
function Bases.comeback(player: Player): number
	local home, W = homes[player], Config.Comeback
	local from = if home and home.save.won == 0 then 1 else W.from
	if not home or home.slump < from then
		return 0
	end
	return math.min(W.most, W.first + (home.slump - from) * W.more)
end

local function step(home: Home, done: number)
	-- (The first few minutes, Shared/First: each thing done once moves the arrow on to the next.)
	if home.save.step == done then
		home.save.step = if done >= First.FIGHT then 0 else done + 1
		home.stepAt = os.clock()
		changed(home)
		if done >= First.FIGHT then
			-- (All five stars: the present they've just won back is theirs, and ready to open. There's no way
			-- back to here, so it's once.)
			Bases.give(home.player, E.firstPrize, true)
			Bases.ripen(home.player)
			show(home.player, "gift", { from = "Orin", cocoon = E.firstPrize, stars = true })
		end
	end
end

-- A golden or a starlit pet, however it was come by: the first time, it goes in the book, with something for it;
-- and with every one of its kind there, their pets earn more for good.
local function stamp(home: Home, id: string, finish: string?)
	local s = home.save
	local page = if finish then s.shine[finish] else nil
	if not page or page[id] then
		return
	end
	page[id] = true
	local rarity = Pets.byId[id].rarity
	local have, all = Economy.set(page, rarity)
	local paid = math.ceil(earns(home) * E.stampPay)
	Bases.pay(home.player, paid)
	show(home.player, "stamp", { id = id, finish = finish, amount = paid, page = if have == all and table.find(Economy.RARITIES, rarity) then rarity else nil })
end

-- A fine pet's number in the world (Services/Numbers), put on it when it comes. nil: it couldn't be had just
-- now, and it's asked for again the next time they're here.
local function number(home: Home, pet: Economy.Owned): number?
	local n = Numbers.take(pet.id)
	if not n or homes[home.player] ~= home or not table.find(home.save.pets, pet) then
		return nil
	end
	pet.no = n
	changed(home, true)
	return n
end

-- A number from 0 to 1, as fine as a number gets: the chances it's held against can be one in a billion.
local function fine(): number
	return (random:NextInteger(0, 2 ^ 26 - 1) * 2 ^ 27 + random:NextInteger(0, 2 ^ 27 - 1)) / 2 ^ 53
end

-- `booster`: a Luck Booster (Shared/Products), for this one cocoon. Whoever asks has made sure there's one to use; it's
-- taken here, with the cocoon, and not a moment before: whatever stops this stops both. Whether it opened.
local function hatch(home: Home, nest: number, booster: Products.Item?): boolean
	local s = home.save
	for k, h in s.hatching do
		if h.nest == nest then
			if clock() < h.opens - 0.5 then
				return false
			end
			if #s.pets >= E.petsMost then
				show(home.player, "full", { most = E.petsMost })
				return false
			end
			-- (Everything it's going to be first, and then it's done.)
			local pet = Pets.inside(h.rarity, random:NextNumber())
			local gates = Luck.gates(h.rarity, random:NextNumber())
			local boost = if booster then booster.times else nil
			local times = Luck.times(gates, boost)
			local size = Luck.size(times, fine())
			if booster then
				local left = (s.luck[booster.id] or 0) - 1
				if left < 0 then
					return false
				end
				s.luck[booster.id] = left
			end
			table.remove(s.hatching, k)
			local new = s.found[pet.id] == nil
			s.found[pet.id] = (s.found[pet.id] or 0) + 1
			s.opened += 1
			local finish = Pets.finish(random:NextNumber(), Bases.luck)
			local owned: Economy.Owned = { uid = s.nextPet, id = pet.id, level = 1, finish = finish, size = size }
			if size then
				s.biggest[pet.id] = Economy.bigger(s.biggest[pet.id], size) :: string
			end
			s.nextPet += 1
			table.insert(s.pets, owned)
			local out = table.find(Economy.shown(s.pets, s.spaces), owned) ~= nil
			local have, all = Economy.set(s.found, h.rarity)
			show(home.player, "hatched", { nest = nest, rarity = h.rarity, id = pet.id, uid = owned.uid, new = new, out = out, finish = finish, size = size, luck = { gates = gates, times = times, boost = boost }, first = s.step == First.OPEN and #s.pets == 1, set = if new and have == all and table.find(Economy.RARITIES, h.rarity) then h.rarity else nil })
			stamp(home, pet.id, finish)
			-- (The best ones, the whole server hears about.)
			local coat = Pets.coat(owned)
			local about = { kind = "hatched", who = home.player.UserId, name = home.player.DisplayName, id = pet.id, finish = coat, size = size, boost = boost, no = nil :: number? }
			if Pets.numbered(pet.rarity) and not Data.trying(home.player) then
				-- (Told with its number, unless that's a long time coming.)
				local told = false
				local function tellAll(no: number?)
					if not told then
						told, about.no = true, no
						news(about)
					end
				end
				task.delay(Config.Numbers.wait, tellAll)
				task.spawn(function()
					local no = number(home, owned)
					if no then
						show(home.player, "numbered", { id = pet.id, uid = owned.uid, no = no })
					end
					tellAll(no)
				end)
			elseif Pets.show(pet.id, coat) >= 2 or (finish and Config.Rarities[pet.rarity].order >= 3) then
				news(about)
			end
			fill(home)
			if s.step == First.OPEN then
				-- (Something to collect, so the next arrow has something under it.)
				s.pad = math.max(s.pad, E.starter.pad)
			end
			step(home, First.OPEN)
			changed(home, true)
			Bases.onHatch(home.player)
			return true
		end
	end
	return false
end

-- They have their first cocoon back from the raccoon: it opens there and then, in their hands. (Seeing what comes
-- out of one is the reason for all the rest, so nobody new waits for it: Shared/First.)
local function freed(home: Home)
	local s = home.save
	local first = s.hatching[1]
	if s.step == First.OPEN and s.opened == 0 and s.orin.snatched and first then
		first.opens = math.min(first.opens, clock())
		hatch(home, first.nest)
	end
end

-- Every cocoon in their nests is ready now, for one of the Hatch Nows they have. Nothing's spent if
-- there's hardly any wait left.
local function hurry(home: Home): boolean
	local s = home.save
	if s.rush < 1 or Economy.longest(s.hatching, clock()) < Config.Rush.use then
		return false
	end
	s.rush -= 1
	local now = clock()
	for _, h in s.hatching do
		h.opens = math.min(h.opens, now)
	end
	changed(home, true)
	return true
end
function Bases.hurry(player: Player): boolean
	local home = homes[player]
	return home ~= nil and hurry(home)
end

local function petOf(home: Home, uid: unknown): (Economy.Owned?, number)
	for k, pet in home.save.pets do
		if pet.uid == uid then
			return pet, k
		end
	end
	return nil, 0
end

---------------------------------------------------------------------------------------------------
-- What a player can ask for
---------------------------------------------------------------------------------------------------
local function feet(player: Player): Vector3?
	local character = player.Character
	local root = character and Bodies.rootOf(character)
	return if root then Bodies.spotOf(root) else nil
end

local function near(home: Home, spot: Vector3, within: number): boolean
	local at = feet(home.player)
	if not at then
		return false
	end
	local gap = at - home.frame * spot
	return Vector3.new(gap.X, 0, gap.Z).Magnitude <= within and math.abs(gap.Y) < 12
end

-- At home, on their feet, and not just seen moving faster than legs go.
local function settled(home: Home): boolean
	return home.player:GetAttribute("Place") == "home" and home.training == nil and not home.frozen and not Bases.leaving(home.player) and os.clock() >= home.track.shutUntil
end

local LANDING = 45 -- seconds anybody is held still at most, waiting for their screen to get the island
local ASK: { [string]: (home: Home, about: any) -> () } = {}

function ASK.ride(home)
	Bases.onRide(home.player)
end
function ASK.home(home)
	Bases.onHome(home.player)
end
-- Back to their own base, from anywhere on the island.
function ASK.base(home)
	if settled(home) and os.clock() >= home.backAt then
		home.backAt = os.clock() + Config.Economy.backWait
		Bases.arrive(home.player)
		show(home.player, "base")
	end
end
function ASK.again(home)
	Bases.onAgain(home.player)
end
local function byNest(home: Home, nest: unknown): boolean
	local spot = if type(nest) == "number" then Plot.Nests[nest] else nil
	-- (The first they've won opens by itself if they never go and do it, wherever they've got to: Controllers/Home.)
	return spot ~= nil and settled(home) and (near(home, spot, 26) or (home.save.opened <= 1 and not First.locked(home.save)))
end
function ASK.open(home, nest)
	if byNest(home, nest) then
		hatch(home, nest)
	end
end
-- The cocoon in this nest, opened with one of the Luck Boosters they have (Services/Shop): whether it was. Nothing's
-- used if it wasn't.
function Bases.lucky(player: Player, nest: unknown, booster: Products.Item): boolean
	local home = homes[player]
	return home ~= nil and byNest(home, nest) and (home.save.luck[booster.id] or 0) >= 1 and hatch(home, nest :: number, booster)
end
function ASK.train(home, kind)
	local levels = home.save.levels :: any
	local level = if type(kind) == "string" then levels[kind] else nil
	if type(level) ~= "number" or not settled(home) then
		return
	end
	local spot: Vector3? = nil
	for _, s in Plot.Stations do
		if s.kind == kind then
			spot = s.at
		end
	end
	local price = Economy.trainPrice(level)
	local character = home.player.Character
	local root = character and Bodies.rootOf(character)
	if not spot or not price or not character or not root or not near(home, spot, 14) or not spend(home, price, "Training", kind) then
		return
	end
	-- The level is theirs from the moment it's paid for; the workout is for the fun of it.
	levels[kind] = level + 1
	home.training = { kind = kind, ends = os.clock() + E.trainTime }
	local at, into = Plot.stand(kind)
	Motion.placed(home.track, home.frame * at, feet(home.player))
	Bodies.place(character, home.frame * at, home.frame:VectorToWorldSpace(into))
	root.Anchored = true
	character:SetAttribute("Training", kind)
	-- (And so is what comes with it.)
	local cocoon = Economy.milestone(level + 1)
	if cocoon then
		Bases.give(home.player, cocoon)
	end
	step(home, First.TRAIN)
	changed(home)
end
-- They've beaten the raccoon, and kept Orin's present. (It's a fight on their own screen, so it's their own
-- screen's word for it: but not sooner than it can be done. It's worth the one cocoon, once.)
function ASK.practice(home)
	if home.save.step == First.FIGHT and os.clock() - home.stepAt >= Config.First.least then
		step(home, First.FIGHT)
	end
end
function ASK.upgradePet(home, uid)
	local pet = petOf(home, uid)
	local price = pet and Economy.petPrice(pet)
	if pet and price and spend(home, price, "Pet level") then
		pet.level += 1
		fond(home, pet)
		show(home.player, "petUp", { id = pet.id, level = pet.level })
		changed(home, true)
	end
end
function ASK.sellPet(home, uid)
	local pet, k = petOf(home, uid)
	if pet and #home.save.pets > 1 then
		table.remove(home.save.pets, k)
		local for_ = Economy.petSells(pet)
		Bases.pay(home.player, for_)
		show(home.player, "sold", { id = pet.id, amount = for_ })
		changed(home, true)
	end
end
-- Three alike become one in the next finish. It keeps the most any of them had learnt, the best mutation, the biggest
-- size and the lowest number.
function ASK.fuse(home, uid)
	local pet = petOf(home, uid)
	local finish = pet and Economy.finer(pet.finish)
	if not pet or not finish then
		return
	end
	local s = home.save
	local twins = Economy.twins(s.pets, pet)
	if #twins < Config.Fuse - 1 then
		return
	end
	for k = 1, Config.Fuse - 1 do
		local other = twins[k]
		pet.level = math.max(pet.level, other.level)
		pet.no = if pet.no and other.no then math.min(pet.no, other.no) else pet.no or other.no
		if other.mutation and Economy.takes(pet, other.mutation) then
			pet.mutation = other.mutation
		end
		pet.size = Economy.bigger(pet.size, other.size)
		if s.buddy == other.uid then
			s.buddy = pet.uid
		end
		table.remove(s.pets, table.find(s.pets, other) :: number)
	end
	pet.finish = finish
	show(home.player, "fused", { id = pet.id, uid = pet.uid, finish = Pets.coat(pet) })
	stamp(home, pet.id, finish)
	if Pets.show(pet.id, Pets.coat(pet)) >= 3 then
		news({ kind = "fused", who = home.player.UserId, name = home.player.DisplayName, id = pet.id, finish = Pets.coat(pet) })
	end
	changed(home, true)
end
-- Five of a kind of cocoon's pets, handed over, for a cocoon of the next kind up. They say which five: each
-- has to be theirs, one that can go, and named once.
function ASK.trade(home, about)
	local s = home.save
	local uids = if type(about) == "table" then about.pets else nil
	local rarity = if type(about) == "table" then Guard.name(about.kind) else nil
	local better = rarity and Economy.nextKind(rarity)
	if type(uids) ~= "table" or not rarity or not better then
		return
	end
	local going: { Economy.Owned } = {}
	local may = Economy.tradable(s.pets, s.buddy, rarity)
	for k = 1, Config.Trade do
		for _, pet in may do
			if pet.uid == uids[k] and not table.find(going, pet) then
				table.insert(going, pet)
			end
		end
	end
	if #going < Config.Trade or #s.pets <= Config.Trade then
		return
	end
	for _, pet in going do
		table.remove(s.pets, table.find(s.pets, pet) :: number)
	end
	s.counts.Trade = (s.counts.Trade or 0) + 1
	Bases.give(home.player, better, true)
	show(home.player, "traded", { kind = rarity, cocoon = better })
	changed(home, true)
end
-- A star: enough of all four kinds of training, and a good deal of money, for more from every pet for good.
function ASK.evolve(home)
	local s = home.save
	local all, most = Economy.trained(s.levels :: any, s.stars)
	local price = Economy.starPrice(s.stars)
	if all < most or not price or not settled(home) or not spend(home, price, "Star") then
		return
	end
	s.stars += 1
	for name, style in Config.Styles do
		if style.stars and s.stars >= style.stars then
			Bases.award(home.player, name)
		end
	end
	tally(home.player, s)
	show(home.player, "evolved", { stars = s.stars })
	news({ kind = "evolved", who = home.player.UserId, name = home.player.DisplayName, stars = s.stars })
	Bases.give(home.player, Config.Stars.gift)
	changed(home, true)
end
-- Who walks with them: a pet, or the same one again to send it home.
function ASK.buddy(home, uid)
	local pet = petOf(home, uid)
	if pet then
		local with = Economy.buddy(home.save.pets, home.save.buddy)
		home.save.buddy = if with == pet then -1 else pet.uid
		if with ~= pet then
			fond(home, pet)
		end
		changed(home, true)
	end
end
function ASK.space(home)
	local price = Economy.spacePrice(home.save.spaces)
	if price and spend(home, price, "Stand") then
		home.save.spaces += 1
		show(home.player, "space", { spaces = home.save.spaces })
		changed(home, true)
	end
end
function ASK.weapon(home, name)
	local w = if type(name) == "string" then Config.Weapons[name] else nil
	if not w then
		return
	end
	if not home.save.weapons[name] then
		-- (Some are sold for Robux: Services/Shop.)
		if w.premium or not spend(home, w.price, "Weapon", name) then
			return
		end
		home.save.weapons[name] = true
		show(home.player, "bought", { weapon = name })
	end
	home.save.weapon = name
	changed(home)
end
-- A weapon or a power that's sold for Robux, for their next round only. Each of them once, ever.
function ASK.try(home, name)
	if type(name) == "string" and Try.can(home.save, name) then
		home.save.trying = name
		show(home.player, "try", { thing = name })
		changed(home)
	elseif type(name) == "string" and Try.kind(name) and home.save.trying ~= name then
		-- (Said, so that the button they pressed doesn't go on saying it's coming.)
		show(home.player, "no", { why = "You can't try that one just now", thing = name })
	end
end
-- (The round's beginning: it's lent, and this was their one time.)
function Bases.lend(player: Player): string?
	local home = homes[player]
	local s = home and home.save
	local name = if s then s.trying else ""
	if not home or not s or name == "" then
		return nil
	end
	s.trying = ""
	s.tries[name] = true
	s.triedAt = s.rides
	changed(home)
	return if Try.owns(s, name) then nil else name
end
-- Trails, auras, wings and crowns are worn on the character, for everyone to see. (A sidekick is his own
-- raccoon: he goes with the player.)
local function dress(home: Home)
	home.player:SetAttribute("Sidekick", if home.save.sidekick ~= "" then home.save.sidekick else nil)
	local character = home.player.Character
	if character then
		character:SetAttribute("Trail", if home.save.trail ~= "" then home.save.trail else nil)
		character:SetAttribute("Aura", if home.save.aura ~= "" then home.save.aura else nil)
		character:SetAttribute("Wings", if home.save.wings ~= "" then home.save.wings else nil)
		character:SetAttribute("Crown", if home.save.crown ~= "" then home.save.crown else nil)
	end
end

-- Buys an ability (it goes into a free slot), or puts one you have on a button.
function ASK.ability(home, about)
	local name = if type(about) == "table" then about.name else nil
	local ability = if type(name) == "string" then Config.Abilities[name] else nil
	if not ability then
		return
	end
	local s = home.save
	if not s.abilities[name] then
		if ability.premium or not spend(home, ability.price, "Ability", name) then
			return
		end
		s.abilities[name] = true
		show(home.player, "bought", { ability = name })
		for k = 1, Config.Slots do
			if s.slots[k] == "" then
				s.slots[k] = name
				break
			end
		end
	else
		local slot = about.slot
		if type(slot) ~= "number" or slot % 1 ~= 0 or slot < 1 or slot > Config.Slots then
			return
		end
		-- (On another button already: the two change places. In this one: it's put away.)
		local was = s.slots[slot]
		for k = 1, Config.Slots do
			if k ~= slot and s.slots[k] == name then
				s.slots[k] = was
			end
		end
		s.slots[slot] = if was == name then "" else name
	end
	changed(home)
end

-- Buys a trail or an aura and puts it on, or puts on or takes off anything they have to wear.
function ASK.style(home, name)
	local style = if type(name) == "string" then Config.Styles[name] else nil
	if not style then
		return
	end
	local s = home.save
	local worn: any = s -- (kept in the save under its kind)
	local on = worn[style.kind]
	local new = if on == name then "" else name
	if not s.styles[name] then
		-- (Some are never sold: they're earned.)
		if style.price <= 0 or not spend(home, style.price, "Style", style.kind) then
			return
		end
		s.styles[name] = true
		show(home.player, "bought", { style = name })
		new = name
	end
	worn[style.kind] = new
	dress(home)
	changed(home)
end
-- Their screen has the island now: they can walk.
local function land(home: Home)
	if home.landed then
		return
	end
	home.landed = true
	local root = Bodies.rootOf(home.player.Character)
	if root and home.player:GetAttribute("Place") == "home" and home.training == nil and not home.frozen then
		root.Anchored = false
	end
end
function ASK.landed(home)
	land(home)
end
-- Their screen has missed something.
function ASK.all(home)
	changed(home)
end
-- (Nobody skips to the battles: only what's left of it for somebody who has been in one.)
function ASK.skip(home)
	if not First.locked(home.save) then
		home.save.step = 0
		changed(home)
	end
end
-- They'd like a message when their pets have earned a while (they've just been asked by Roblox itself).
function ASK.remind(home)
	home.save.remind = true
	changed(home)
end
function ASK.setting(home, about)
	if type(about) ~= "table" then
		return
	end
	local s = home.save.settings
	for _, name in { "music", "sounds" } do
		local v = about[name]
		if type(v) == "number" and v == v then
			(s :: any)[name] = math.clamp(v, 0, 1)
		end
	end
	if type(about.calm) == "boolean" then
		s.calm = about.calm
	end
	if type(about.tips) == "boolean" then
		s.tips = about.tips
	end
end
-- Orin has told them something he only says once.
function ASK.orin(home, about)
	if type(about) == "string" and OrinBook.NOTES[about] then
		home.save.orin[about] = true
		if about == "snatched" then
			freed(home)
		end
	end
end

-- Something only their screen can see: they took Orin up on an idea, say, or waved him away. (It's their
-- device's word, so nothing goes by it but what's shown to them.)
function ASK.saw(home, about)
	local what, id = if type(about) == "table" then about.what else nil, if type(about) == "table" then about.id else nil
	if type(what) == "string" and Mind.SCREEN[what] then
		Mind.heard(home.save.mind, home.save.rides, what, if type(id) == "string" and Ideas.IDS[id] then id else nil)
	end
end

-- The While You Wait phone: a game begun, or how one went. (Their device plays it, so it's their device's
-- word; but not for more than there has been time for. It's worth nothing but having done it.)
function ASK.phone(home, about)
	if type(about) ~= "table" then
		return
	end
	local p, now = home.phone, os.clock()
	local begin, what, n = about.begin, about.what, about.n
	if type(begin) == "string" and Config.Phone.games[begin] then
		p.game, p.from = begin, now
	elseif what == "cuddles" then
		if now - p.cuddled >= Config.Phone.cuddle then
			p.cuddled = now
			home.save.phone.cuddles = math.min(Config.Phone.most, home.save.phone.cuddles + 1)
			fond(home, Economy.buddy(home.save.pets, home.save.buddy))
			changed(home)
		end
	elseif type(what) == "string" and what == p.game and type(n) == "number" and n == n and n % 1 == 0 then
		local about_ = Config.Phone.games[what]
		local could = (math.floor((now - p.from) / about_.gap) + 2) * about_.each
		p.game = ""
		local kept = home.save.phone :: any
		if n > kept[what] and n <= math.min(could, Config.Phone.most) then
			kept[what] = n
			bests(home)
			changed(home)
		end
	end
end

function Bases.ask(player: Player, what: unknown, about: unknown)
	local home = homes[player]
	local act = if type(what) == "string" then ASK[what] else nil
	local more = if type(what) == "string" then Bases.more[what] else nil
	if not home or not (act or more) then
		return
	end
	-- (A few a second at most, and nothing to do with a base from inside the arena.)
	local now, a = os.clock(), home.asks
	a.left = math.min(8, a.left + (now - a.at) * 6)
	a.at = now
	if a.left >= 1 then
		a.left -= 1
		if act then
			act(home, about)
		elseif more then
			more(player, about)
		end
	end
end

---------------------------------------------------------------------------------------------------
-- Coming and going
---------------------------------------------------------------------------------------------------
-- How fast they walk on the island: a little faster the more they've trained.
function Bases.pace(player: Player): number
	local home = homes[player]
	return (E.homeRun[1] + (E.homeRun[2] - E.homeRun[1]) * Stats.far(if home then home.save.levels.speed else 0)) * Bases.quick
end
-- (That has changed for everybody.)
function Bases.stride(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and homes[player] and player:GetAttribute("Place") == "home" then
		humanoid.WalkSpeed = Bases.pace(player)
	end
end

-- (Anybody off on a ride is free to walk where they get to, whatever their screen has said.)
function Bases.land(player: Player)
	local home = homes[player]
	if home then
		land(home)
	end
end
-- Puts a player in their base, looking in at their pets.
function Bases.arrive(player: Player)
	local home, character = homes[player], player.Character
	if not home then
		return
	end
	local root = Bodies.rootOf(character)
	if not character or not root then
		-- (No body just now: the next one they get belongs here.)
		player:SetAttribute("Place", "home")
		return
	end
	dress(home)
	local at = home.frame * Plot.Arrive
	-- (Ask for the ground there first: on a phone it may not have loaded yet.)
	task.spawn(function()
		pcall(function()
			local p: any = player
			p:RequestStreamAroundAsync(at, 3)
		end)
	end)
	-- (Held still until their screen has the island: it's a lot to send, and until then there's no floor.)
	root.Anchored = home.frozen or not home.landed
	Motion.placed(home.track, at, feet(player))
	Bodies.place(character, at, home.frame.LookVector)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = Bases.pace(player)
		humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	end
	player:SetAttribute("Place", "home")
end

local function opened(player: Player, save: Data.Save)
	local k = 1
	while places[k] do
		k += 1
	end
	if k > Plot.COUNT then
		player:Kick("Every base here is taken. Please join again to find a server with room.")
		return
	end
	places[k] = player
	local home: Home = {
		player = player,
		k = k,
		frame = Plot.frame(k),
		save = save,
		dirty = true,
		only = false,
		track = Motion.new(),
		seen = true,
		asks = { left = 8, at = os.clock() },
		phone = { game = "", from = 0, cuddled = -math.huge },
		saidAt = 0,
		padAt = 0,
		paidAt = -math.huge,
		boost = 1,
		slump = 0,
		frozen = false,
		landed = false,
		came = os.clock(),
		stepAt = os.clock(),
		free = false,
		backAt = 0,
	}
	homes[player] = home
	player:SetAttribute("Base", k)
	tally(player, save)
	bests(home)
	local now = clock()
	Mind.wake(save.mind, math.floor(now / 86400))
	if save.seen == 0 then
		-- Someone new: a cocoon already opening, and almost ready.
		table.insert(save.hatching, { nest = 1, rarity = E.starter.rarity, opens = now + E.starter.open, of = E.starter.open })
	else
		local made = Economy.asleep(save, now - save.seen)
		if now - save.seen > 120 and made >= 1 then
			save.pad += made
			show(player, "away", { seconds = now - save.seen, amount = made })
		end
	end
	save.seen = now
	-- (Paid to face Vespera, and the server went before the battle began: theirs again.)
	if save.vespera.paid > 0 then
		save.money = math.min(E.moneyMost, save.money + save.vespera.paid)
		show(player, "vespera", { what = "refund", amount = save.vespera.paid })
		save.vespera.paid = 0
	end
	fill(home)
	Bases.arrive(player)
	publish(home)
	tell(home)
	Bases.onOpened(player)
	-- (Any fine pet that hasn't its number: from before there were any, or when it couldn't be had.)
	if not Data.trying(player) then
		task.delay(6, function()
			for _, pet in table.clone(save.pets) do
				if homes[player] ~= home then
					return
				elseif not pet.no and Pets.numbered(Pets.byId[pet.id].rarity) then
					number(home, pet)
					task.wait(0.4)
				end
			end
		end)
	end
end

local function closed(player: Player, save: Data.Save)
	local home = homes[player]
	-- (Without a base, because there was none free, they were never really here: someone new is still
	-- new next time, and what's been earned meanwhile is still to come.)
	if home then
		Bases.refund(player, Bases.onClosed(player))
		save.seen = clock()
		Steady.run("Remind", Bases.onGone, player, save)
		Steady.run("Track", Bases.onLeft, player, save, os.clock() - home.came)
		homes[player] = nil
		places[home.k] = nil
		local f = shelf:FindFirstChild("Home" .. home.k)
		if f then
			for _, name in { "Owner", "OwnerName", "Pets", "Nests", "Spaces" } do
				f:SetAttribute(name, nil)
			end
			player:SetAttribute("Buddy", nil)
			player:SetAttribute("Sidekick", nil)
		end
		word(modelOf(home.k), "Owner", "Name", "Free base")
		word(modelOf(home.k), "Owner", "Money", "")
	end
end

-- One base's share of a beat.
local function keep(player: Player, home: Home, now: number, passed: number)
	local s = home.save
	if now - home.came > LANDING then
		land(home)
	end
	local income = earns(home)
	local most = Economy.padMost(income)
	if s.pad < most then
		s.pad = math.min(most, s.pad + income * passed)
	end
	s.seen = clock()
	local at = if player:GetAttribute("Place") == "home" and not home.training then feet(player) else nil
	if at and not home.free and not Motion.sample(home.track, now, at, E.homeRun[2] * Bases.quick) then
		Guard.note(player, "island", now)
	end
	-- Standing on the pad picks up what's there, once a second. (With Auto Collect it comes by itself,
	-- wherever they are, and nothing's said about it: the money just goes up.)
	if s.pad >= 1 and now >= home.padAt then
		local on = settled(home) and near(home, Plot.Pad, 5.5)
		if on or (s.auto and not home.frozen) then
			home.padAt = now + (if on then 1 else Config.Auto.every)
			local amount = math.floor(s.pad)
			s.pad -= amount
			Bases.pay(player, amount)
			if on then
				-- (Still standing there: the money ticks up quietly.)
				show(player, "collected", { amount = amount, more = now - home.paidAt < 3 })
				home.paidAt = now
			end
			step(home, First.PAD)
		end
	end
	-- (The raccoon's got stuck somewhere, or they've no interest in him: never shut out of the battles.)
	if First.locked(s) and now - home.stepAt > Config.First.shut then
		s.orin.snatched = true
		changed(home)
	end
	-- (They'd got it back when they left, or before it opened there and then.)
	if s.step == First.OPEN and s.orin.snatched and settled(home) then
		freed(home)
	end
	-- (Something's wrong with the practice fight, or they'll have nothing to do with it: never shut out for good.)
	if s.step == First.FIGHT and now - home.stepAt > Config.First.most then
		step(home, First.FIGHT)
	end
	local t = home.training
	if t and now >= t.ends then
		home.training = nil
		local character = player.Character
		local root = character and Bodies.rootOf(character)
		if character and root then
			root.Anchored = false
			character:SetAttribute("Training", nil)
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if humanoid and t.kind == "speed" then
				humanoid.WalkSpeed = Bases.pace(player)
			end
		end
		-- (Every tenth level brings a cocoon.)
		local level = (s.levels :: any)[t.kind]
		show(player, "trained", { stat = t.kind, level = level, cocoon = Economy.milestone(level) })
		changed(home, true)
	end
	if home.seen and now - home.saidAt >= 0.5 then
		home.seen = false
		home.saidAt = now
		publish(home)
	end
	if home.dirty then
		home.dirty = false
		tell(home)
	end
end

local wait_ = 0
function Bases.step(now: number, dt: number)
	wait_ += dt
	if wait_ < 0.25 then
		return
	end
	local passed = wait_
	wait_ = 0
	for player, home in homes do
		Steady.run("Base", keep, player, home, now, passed)
	end
end

-- Ready to be put to work: in a workout, or not at home at all?
function Bases.busy(player: Player): boolean
	local home = homes[player]
	return home == nil or home.training ~= nil or home.frozen
end

-- The elevator's fare: what was paid, or nil if they can't ride.
function Bases.fare(player: Player): number?
	local home = homes[player]
	if not home then
		return nil
	end
	if First.locked(home.save) then
		return nil -- (the battles aren't open to them yet)
	end
	local price = Economy.ride(home.save.rides, home.save.money)
	if price > 0 and not spend(home, price, "Ride") then
		return nil
	end
	home.save.rides += 1
	changed(home)
	return price
end

-- Something to wear that can't be bought: theirs now. `quiet`: whoever asks will say so themselves.
local function award(home: Home, name: string, quiet: boolean?)
	if Config.Styles[name] and not home.save.styles[name] then
		home.save.styles[name] = true
		if not quiet then
			show(home.player, "earned", { style = name })
		end
		changed(home)
	end
end

function Bases.award(player: Player, name: string, quiet: boolean?)
	local home = homes[player]
	if home then
		award(home, name, quiet)
	end
end

-- Something paid for with Robux (Services/Shop): theirs, and put straight to use if there's room.
Bases.onStorm = function(_player: Player) end -- (set by Services/Party) they've paid for a Cocoon Storm
-- (`Bases.keep`: only written into a save, with nobody there to see it.)
function Bases.keep(s: Data.Save, item: Products.Item, name: string?)
	if item.kind == "weapon" and name then
		s.weapons[name] = true
		s.weapon = name
	elseif item.kind == "ability" and name then
		s.abilities[name] = true
		if not table.find(s.slots, name) then
			for k = 1, Config.Slots do
				if s.slots[k] == "" then
					s.slots[k] = name
					break
				end
			end
		end
	elseif item.kind == "time" then
		s.extra = math.min(Config.Extra.most, s.extra + (item.count or 1))
	elseif item.kind == "hatch" then
		s.rush = math.min(Config.Rush.most, s.rush + 1)
	elseif item.kind == "luck" then
		-- (Paid for is paid for: how many can be put by is asked before it's sold, and never here.)
		s.luck[item.id] = (s.luck[item.id] or 0) + 1
	elseif item.kind == "auto" then
		s.auto = true
	elseif item.kind == "pack" then
		s.pack = true
		local worn: any = s
		for _, x in item.with or ({} :: { { kind: string, gives: string } }) do
			if x.kind == "weapon" then
				s.weapons[x.gives] = true
				s.weapon = x.gives
			else
				s.styles[x.gives] = true
				worn[Config.Styles[x.gives].kind] = x.gives
			end
		end
	elseif name and Config.Styles[name] then
		s.styles[name] = true
		local worn: any = s
		worn[Config.Styles[name].kind] = name
	end
end
function Bases.grant(player: Player, item: Products.Item, name: string?)
	local home = homes[player]
	if not home then
		return
	end
	Bases.keep(home.save, item, name)
	local used: boolean? = nil
	if item.kind == "hatch" then
		-- (Used at once. If they've nothing hatching by now, it's kept for the next that is.)
		used = hurry(home)
	elseif item.kind == "storm" then
		Bases.onStorm(player)
	elseif item.kind == "auto" then
		home.padAt = 0
	elseif item.kind == "pack" or item.kind == "season" or item.kind == "style" then
		dress(home)
	end
	show(player, "paid", { item = item.id, name = name, used = used })
	changed(home)
end
-- Takes a price, for something that isn't sold here. False (and they're told) if they can't pay it.
function Bases.charge(player: Player, price: number, on: string): boolean
	local home = homes[player]
	return home ~= nil and spend(home, price, on)
end
-- What their pets earn a second.
function Bases.earns(player: Player): number
	local home = homes[player]
	return if home then earns(home) else 0
end
-- What they wear, put on the body they have now.
function Bases.dress(player: Player)
	local home = homes[player]
	if home then
		dress(home)
	end
end

-- A pet that didn't come from a cocoon: a season's, for winning enough.
function Bases.addPet(player: Player, id: string, finish: string?)
	local home = homes[player]
	if home and Pets.byId[id] then
		local s = home.save
		s.found[id] = (s.found[id] or 0) + 1
		table.insert(s.pets, { uid = s.nextPet, id = id, level = 1, finish = finish })
		s.nextPet += 1
		stamp(home, id, finish)
		changed(home, true)
	end
end

-- Something in their save has changed: tell them.
function Bases.touch(player: Player)
	local home = homes[player]
	if home then
		changed(home)
	end
end

-- How much more somebody's pets earn, for their friends being here.
function Bases.boost(player: Player, times: number)
	local home = homes[player]
	if home and home.boost ~= times then
		home.boost = times
		changed(home)
	end
end

-- The owner's (Services/Owner). Moves somebody on the island: not out of a round, or a workout.
function Bases.put(player: Player, at: Vector3): boolean
	local home, character = homes[player], player.Character
	if not home or not character or player:GetAttribute("Place") ~= "home" or home.training or Bases.leaving(player) then
		return false
	end
	Motion.placed(home.track, at, feet(player))
	Bodies.place(character, at, Vector3.new(-1, 0, 0))
	return true
end
-- Holds somebody still, or lets them go.
function Bases.freeze(player: Player, on: boolean): boolean
	local home, character = homes[player], player.Character
	local root = character and Bodies.rootOf(character)
	if not home or not root or player:GetAttribute("Place") ~= "home" or home.training or Bases.leaving(player) then
		return false
	end
	home.frozen = on
	root.Anchored = on or not home.landed
	return true
end
-- Lets go of them for sure, wherever they've got to since.
function Bases.thaw(player: Player)
	local home = homes[player]
	if home and not Bases.freeze(player, false) then
		home.frozen = false
	end
end
function Bases.frozen(player: Player): boolean
	local home = homes[player]
	return home ~= nil and home.frozen
end
-- Lets the owner move as they like, or not.
function Bases.free(player: Player, on: boolean)
	local home = homes[player]
	if home and home.free ~= on then
		home.free = on
		local at = feet(player)
		if at then
			Motion.placed(home.track, at)
		end
	end
end
Bases.feet = feet

function Bases.players(): { Player }
	local list: { Player } = {}
	for player in homes do
		table.insert(list, player)
	end
	return list
end

-- One of the owner's shows has landed on one of their pets: the best on show that would be better for it, or
-- (`any`, from 0 to 1) whichever that is of all of those. nil: there's none.
function Bases.mutate(player: Player, mutation: string, any: number?): Economy.Owned?
	local home = homes[player]
	if not home or not Config.Mutations[mutation] then
		return nil
	end
	local may: { Economy.Owned } = {}
	for _, pet in Economy.shown(home.save.pets, home.save.spaces) do
		if Economy.takes(pet, mutation) then
			table.insert(may, pet)
		end
	end
	local pet = may[if any then math.min(#may, math.floor(any * #may) + 1) else 1]
	if pet then
		pet.mutation = mutation
		show(player, "mutated", { id = pet.id, uid = pet.uid, coat = Pets.coat(pet), mutation = mutation })
		changed(home, true)
	end
	return pet
end
-- Which base is theirs.
function Bases.at(player: Player): number?
	local home = homes[player]
	return if home then home.k else nil
end

function Bases.won(player: Player)
	local home = homes[player]
	if home then
		home.slump = 0
		home.save.won += 1
		for name, style in Config.Styles do
			if style.won and home.save.won >= style.won then
				award(home, name)
			end
		end
		tally(player, home.save)
		changed(home)
	end
end

function Bases.start(lobby: Instance)
	models = lobby:FindFirstChild("Bases")
	Data.onOpen = opened
	Data.onClose = closed
	Net.event("Ask").OnServerEvent:Connect(function(player: Player, what: unknown, about: unknown)
		if Guard.allow(player, os.clock()) then
			Bases.ask(player, what, about)
		end
	end)
	-- (A new body appears at the welcome arch: it belongs at home. RoundService moves it on if they
	-- were in a round, and Court if they were facing Vespera.)
	local function watch(player: Player)
		player.CharacterAdded:Connect(function(character: Model)
			local home = homes[player]
			if home then
				home.training = nil
				-- (It appears a long way from the last one: that isn't running.)
				Motion.pause(home.track)
			end
			character:WaitForChild("HumanoidRootPart", 10)
			character:WaitForChild("Humanoid", 10)
			task.wait()
			if player.Character ~= character then
				return
			elseif player:GetAttribute("Place") ~= "arena" and player:GetAttribute("Place") ~= "domain" then
				Bases.arrive(player)
			elseif home then
				dress(home)
			end
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Data.start()
end

function Bases.peek()
	return { homes = homes, places = places }
end

return Bases
