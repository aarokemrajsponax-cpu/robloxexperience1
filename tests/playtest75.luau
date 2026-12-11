--!nocheck
-- (Build 133) A playtest of twenty guests in one server for up to an hour and a quarter: who they
-- are (a kid off a TikTok ad, a teen off Reddit, an adult who wants a good game, a returning
-- regular), what they do, how long they'd stay, and what they'd spend.
--
-- What's REAL here (the house's own code and figures): every Gilt payment (server/Gilt: the boosts,
-- the Hot Spot, the day's soft cap, Ascension), each game's rewards (Steal a Luxe, the Basement,
-- Luxury Trivia, the Grand Prix, the Executive Suite, the Salon's tables), the play gifts' ladder,
-- the Gilded Wheel's prizes and odds, the Evening Commissions and their pay, the brainrot squad's
-- rates and tip jar, squad places, Ascension, the Lucky Boxes' odds, the Boutique's prices and every
-- product's Robux price, and where each offer is shown (once a session, after which run, and so on).
--
-- What's MODELLED (estimates, written down below so they can be argued with): how long things take
-- a person (TIMES), how interested each guest stays (ATTENTION: it drains with time and dead time,
-- and rises with rewards, new things and goals; a guest leaves when it runs out), and whether they'd
-- buy an offer they're shown (BUY: a chance from their own wish to spend and how much the offer
-- answers what they feel right then). It is a model of people, not people: use it to compare one
-- build against another and to find dead time, walls and noise, never as a revenue forecast.
--
-- Usage (from the repo root):  rojo sourcemap default.project.json -o sourcemap.json
--                              lune run tests/playtest75.luau

local H = require("./harness")
local check = H.check
local module, profiles = H.module, H.profiles

H.stubs["ServerScriptService.Server.Staff.Rig"] = function()
	return {
		build = function()
			error("no rigs under Lune")
		end,
		look = function()
			return {}
		end,
	}
end

local Config = H.Config
-- BEFORE=1: the house as it was before Build 133's fixes (no heist tips, no second wind, the
-- tables at their old pay), to compare.
local BEFORE = (require("@lune/process").env.BEFORE == "1")
Config.data.Gilt.payoutScale = 10 -- (the house as it ships)
Config.data.HotSpot.enabled = true
local Fortune = module("ReplicatedStorage", "Shared", "Fortune")
local HotSpot = module("ReplicatedStorage", "Shared", "HotSpot")
local LuxePlan = module("ReplicatedStorage", "Shared", "Luxe")
local BasementPlan = module("ReplicatedStorage", "Shared", "Basement")
local Wardrobe = module("ReplicatedStorage", "Shared", "Wardrobe")
local BrainrotList = module("ReplicatedStorage", "Shared", "Brainrots")
local Curios = module("ReplicatedStorage", "Shared", "Curios")
local GalaRules = module("ReplicatedStorage", "Shared", "Gala")
local ExecPlan = module("ReplicatedStorage", "Shared", "Executive")
local LUXE = Config.data.Attractions.luxe
if BEFORE then
	ExecPlan.Tips = {}
	LUXE.secondWind = 1
	Config.data.Gilt.gameScale.tables = 1
end
local GiftLadder = module("ReplicatedStorage", "Shared", "PlayGifts")
local WheelRules = module("ReplicatedStorage", "Shared", "Wheel")
local Commissions = module("ReplicatedStorage", "Shared", "Commissions")
local IncomeRules = module("ReplicatedStorage", "Shared", "Income")
local AscRules = module("ReplicatedStorage", "Shared", "Ascension")
local LuckyBoxes = module("ReplicatedStorage", "Shared", "LuckyBoxes")
local Scoring = module("ReplicatedStorage", "Shared", "Scoring")
local ProductConfig = module("ReplicatedStorage", "Shared", "ProductConfig")
local Showtime = module("ReplicatedStorage", "Shared", "Showtime")
local HourlyDrop = module("ReplicatedStorage", "Shared", "HourlyDrop")
local Gilt = module("ServerScriptService", "Server", "Gilt")
local Basement = module("ServerScriptService", "Server", "Attractions", "Basement")
local Shop = module("ServerScriptService", "Server", "Shop")

local SESSION = 75 * 60
local START = 1800000000 + 7 * 60
local simNow = START
local byPlayer = {}
Gilt.hotspot = function(player)
	return HotSpot.bonusIn(player:GetAttribute("Attraction"), simNow)
end
Gilt.ascension = function(player)
	local s = byPlayer[player]
	return if s then AscRules.mult(s.asc) else 1
end

local rng = { state = 133 }
function rng:n()
	self.state = (self.state * 1103515245 + 12345) % 2147483648
	return self.state / 2147483648
end
function rng:int(a, b)
	return a + math.floor(self:n() * (b - a + 1))
end

local function robux(key: string): number
	local e = ProductConfig.byKey[key]
	return if e and e.Pricing then e.Pricing.ReferencePrice else 0
end

---------------------------------------------------------------------------------------------------
-- TIMES: how long things take a person (seconds). Estimates; pace > 1 is slower (a phone, a kid).
---------------------------------------------------------------------------------------------------
local TIMES = {
	load = 12, -- joining: the place loads (a phone a little longer: pace)
	intro = 6, -- the opening (skippable from 0.3 s; most watch it)
	title = 6, -- the Home Screen to Play
	giftPick = 14, -- the welcome gift: choose, its reveal
	collectFirst = 6, -- the first Gilt collected
	tour = 210, -- the Concierge's tour, all sixteen cards (optional)
	luxePiece = 18,
	luxeEscape = 35,
	luxeCaught = 0.05,
	stage = 26,
	stageSlow = 40,
	fall = 15,
	round = 150,
	raceWait = 50,
	race = 100,
	executive = 1260, -- (Build 133: the heist is now played against its clocks below; kept for reference)
	executiveJoinWait = 120, -- joining opens five minutes before the hour: the wait in the lift hall
	tableRun = 240, -- a banked run at a Salon table (several rounds)
	travel = 25,
	shop = 40,
	gift = 6, -- opening a play gift from its chip
	spin = 9, -- the wheel turns
	card = 4, -- reading and closing a card (the jar's, an offer)
	asc = 20, -- the Ascension panel, the moment
}

---------------------------------------------------------------------------------------------------
-- ATTENTION (0 to 100): estimates. A guest leaves when it reaches LEAVE.
---------------------------------------------------------------------------------------------------
local ATT = {
	start = { tiktok = 55, reddit = 60, youtube = 60, friend = 72, search = 62, returning = 78 },
	drain = 1.5, -- a minute, times the guest's own boredom
	waitDrain = 2.2, -- extra a minute while waiting (loading, the lift hall, a race's gathering, walking)
	LEAVE = 12,
	moneyMax = 11, -- the most a single payment can lift it
	newGame = 7,
	brainrot = { Common = 4, Uncommon = 5, Rare = 7, Epic = 10, Legendary = 14, Mythic = 18, Secret = 22, Limited = 12 },
	cosmetic = 4,
	place = 6,
	ascend = 14,
	gift = 2,
	spin = 3,
	jackpot = 10,
	quest = 4,
	trio = 6,
	heistWon = 10,
	clear = 10,
	raceWin = 6,
	caught = 7,
	fall = 1.5,
	rage = 5, -- a Basement stage that took three falls or more
	heistLost = 6,
	noise = 2, -- each card past three in five minutes
	repeatFade = 0.88, -- a game's lift fades this much each time it's played again in a visit
}

---------------------------------------------------------------------------------------------------
-- The guests
---------------------------------------------------------------------------------------------------
-- source: where they came from; boredom: how fast attention drains (1 normal); greed: how much
-- money moves them; novelty: how much new things do; spend: their wish to spend Robux (0 to 1);
-- budget: Robux they have; likes: how much each game appeals (0 to 1, missing = 0.4); plan: how
-- they choose ("fun": what feels best now, "follow": the goal card, then fun, "fixed", "switch",
-- "afk"); tour: takes the Concierge's tour; back: a returning guest's earlier progress.
local PEOPLE = {
	{ name = "Jay", age = 8, who = "TikTok ad, wants action now", source = "tiktok", device = "phone", skill = 0.3, pace = 1.4, boredom = 1.5, greed = 0.9, novelty = 1.2, spend = 0.35, budget = 400, plan = "follow", likes = { luxe = 0.9, basement = 0.7, race = 0.8 } },
	{ name = "Lily", age = 10, who = "TikTok ad, loves pets and collecting", source = "tiktok", device = "tablet", skill = 0.35, pace = 1.3, boredom = 1.3, greed = 0.7, novelty = 1.1, spend = 0.45, budget = 800, plan = "follow", likes = { luxe = 0.7, gala = 0.8 }, collects = true },
	{ name = "Max", age = 12, who = "Reddit post, competitive", source = "reddit", device = "desktop", skill = 0.8, pace = 0.9, boredom = 1.1, greed = 1.0, novelty = 0.9, spend = 0.25, budget = 1000, plan = "fun", likes = { basement = 0.9, race = 0.9, executive = 0.8 } },
	{ name = "Ava", age = 14, who = "TikTok ad, skeptical, switches fast", source = "tiktok", device = "phone", skill = 0.5, pace = 1.15, boredom = 1.7, greed = 0.8, novelty = 1.3, spend = 0.15, budget = 200, plan = "switch" },
	{ name = "Noah", age = 9, who = "friend's invite, plays with them", source = "friend", device = "phone", skill = 0.35, pace = 1.35, boredom = 1.0, greed = 0.7, novelty = 1.0, spend = 0.3, budget = 400, plan = "fun", likes = { gala = 0.9, race = 0.9, luxe = 0.6 } },
	{ name = "Zoe", age = 16, who = "YouTube video, wants to get rich", source = "youtube", device = "desktop", skill = 0.7, pace = 1.0, boredom = 1.0, greed = 1.3, novelty = 0.8, spend = 0.3, budget = 1700, plan = "fun", likes = { luxe = 0.9, executive = 0.9, basement = 0.6 } },
	{ name = "Ben", age = 11, who = "Reddit ad, gets bored easily", source = "reddit", device = "desktop", skill = 0.55, pace = 1.0, boredom = 1.8, greed = 0.9, novelty = 1.2, spend = 0.2, budget = 400, plan = "fun", likes = { race = 0.8, basement = 0.7 } },
	{ name = "Mia", age = 13, who = "TikTok ad, fashion and status", source = "tiktok", device = "phone", skill = 0.45, pace = 1.2, boredom = 1.2, greed = 0.8, novelty = 1.0, spend = 0.5, budget = 1000, plan = "follow", likes = { gala = 0.9, luxe = 0.6 }, shopper = true },
	{ name = "Leo", age = 7, who = "younger sibling, taps everything", source = "friend", device = "tablet", skill = 0.15, pace = 1.6, boredom = 1.4, greed = 0.6, novelty = 1.4, spend = 0.2, budget = 80, plan = "switch" },
	{ name = "Ivy", age = 15, who = "searching 'brainrot tycoon'", source = "search", device = "desktop", skill = 0.6, pace = 1.0, boredom = 1.0, greed = 1.1, novelty = 0.9, spend = 0.35, budget = 800, plan = "fun", likes = { luxe = 0.8, basement = 0.6 }, collects = true },
	{ name = "Dan", age = 24, who = "adult, wants a good game, plays tables", source = "search", device = "desktop", skill = 0.75, pace = 0.95, boredom = 0.9, greed = 0.8, novelty = 0.9, spend = 0.4, budget = 2000, plan = "fun", likes = { tables = 0.9, executive = 0.8, basement = 0.6 }, tour = true },
	{ name = "Kim", age = 31, who = "adult, casual on a phone at lunch", source = "reddit", device = "phone", skill = 0.5, pace = 1.2, boredom = 1.1, greed = 0.9, novelty = 0.8, spend = 0.35, budget = 1000, plan = "fun", likes = { tables = 0.7, luxe = 0.6, gala = 0.6 }, minutes = 30 },
	{ name = "Raj", age = 19, who = "min-maxer, grinds the best rate", source = "youtube", device = "desktop", skill = 0.9, pace = 0.85, boredom = 0.8, greed = 1.4, novelty = 0.6, spend = 0.3, budget = 2000, plan = "fun", likes = { executive = 1.0, basement = 0.8, luxe = 0.8 } },
	{ name = "Sky", age = 12, who = "AFK farmer: parks and lets the squad earn", source = "friend", device = "desktop", skill = 0.3, pace = 1.0, boredom = 0.5, greed = 1.0, novelty = 0.5, spend = 0.2, budget = 400, plan = "afk" },
	{ name = "Ana", age = 10, who = "TikTok ad, unlucky, falls a lot", source = "tiktok", device = "phone", skill = 0.1, pace = 1.4, boredom = 1.3, greed = 0.8, novelty = 1.1, spend = 0.3, budget = 400, plan = "follow", likes = { basement = 0.6, luxe = 0.6, gala = 0.7 } },
	{ name = "Tom", age = 13, who = "returning regular, day 4", source = "returning", device = "desktop", skill = 0.7, pace = 1.0, boredom = 1.0, greed = 1.1, novelty = 0.8, spend = 0.35, budget = 1000, plan = "fun", likes = { luxe = 0.8, executive = 0.9, race = 0.6 }, back = { gilt = 1800000, rots = { "croissantino", "fromaggio", "teacupo" }, places = 1, asc = 0, giftsSeconds = 0 } },
	{ name = "Eve", age = 17, who = "returning whale-ish, day 12", source = "returning", device = "desktop", skill = 0.85, pace = 0.9, boredom = 0.9, greed = 1.2, novelty = 0.7, spend = 0.6, budget = 4500, plan = "fun", likes = { executive = 1.0, basement = 0.8, luxe = 0.8 }, back = { gilt = 30000000, rots = { "dragoDorato", "moonCheese", "teacupo", "croissantino", "fromaggio" }, places = 2, asc = 2 }, shopper = true },
	{ name = "Gia", age = 11, who = "friend's invite, social, party games", source = "friend", device = "phone", skill = 0.5, pace = 1.25, boredom = 1.1, greed = 0.6, novelty = 1.0, spend = 0.3, budget = 400, plan = "fun", likes = { gala = 1.0, race = 0.8 } },
	{ name = "Oli", age = 9, who = "YouTube ad, wants the heist", source = "youtube", device = "tablet", skill = 0.4, pace = 1.3, boredom = 1.2, greed = 0.9, novelty = 1.1, spend = 0.25, budget = 400, plan = "fun", likes = { executive = 1.0, luxe = 0.8 } },
	{ name = "Pat", age = 40, who = "parent playing with their kid, patient", source = "friend", device = "desktop", skill = 0.6, pace = 1.0, boredom = 0.7, greed = 0.6, novelty = 0.8, spend = 0.25, budget = 1000, plan = "fun", likes = { tables = 0.8, gala = 0.7, race = 0.7 }, tour = true },
}

local SHELF = {}
for _, item in Wardrobe.all do
	if item.source == "gilt" and not Wardrobe.retired(item) then
		local price = Shop.giltPriceOf(item)
		if price then
			table.insert(SHELF, { id = item.id, name = item.name, price = price })
		end
	end
end
table.sort(SHELF, function(a, b)
	return a.price < b.price
end)

---------------------------------------------------------------------------------------------------
-- One guest
---------------------------------------------------------------------------------------------------
local function moment(s, what: string, kind: string?)
	table.insert(s.moments, s.t)
	if #s.log < 600 then
		table.insert(s.log, string.format("%5.1f  [%3d]  %s", s.t / 60, math.floor(s.att + 0.5), what))
	end
end

local function complain(s, key: string, text: string)
	if not s.said[key] then
		s.said[key] = text
		table.insert(s.complaints, { key = key, text = text, at = s.t })
	end
end

local function lift(s, amount: number)
	s.att = math.clamp(s.att + amount, 0, 100)
end

-- The squad's Gilt an hour now (the house's own figure: each brainrot's rate, times Ascension and
-- the Index).
local function squadRate(s): number
	local rate = 0
	local found = {}
	for _, id in s.rots do
		if not found[id] then
			found[id] = true
		end
	end
	local n = 0
	for id in found do
		n += 1
	end
	local slots = BrainrotList.SLOTS + s.places
	local list = {}
	for id in found do
		table.insert(list, BrainrotList.rate(id, 1, nil))
	end
	table.sort(list, function(a, b)
		return a > b
	end)
	for i = 1, math.min(slots, #list) do
		rate += list[i]
	end
	return rate * AscRules.mult(s.asc) * (1 + AscRules.indexBonus(n))
end

local function hourly(s): number
	return squadRate(s) + s.data.income.play
end

-- What a payment feels like: big against five minutes of the guest's own earning.
local function feel(s, paid: number, weight: number?): number
	local ref = math.max(2000, hourly(s) / 12)
	-- (Habit: each payment in the last five minutes makes the next feel a little less.)
	local recent = 0
	s.paidAt = s.paidAt or {}
	for _, at in s.paidAt do
		if s.t - at <= 300 then
			recent += 1
		end
	end
	table.insert(s.paidAt, s.t)
	local habit = 0.85 ^ recent
	return math.min(ATT.moneyMax, habit * (weight or 1) * s.p.greed * 3 * math.log(1 + paid / ref, 2))
end

-- A game's lift fades as it's played again and again in a visit.
local function fade(s, game: string): number
	local n = s.plays[game] or 0
	return math.max(0.35, ATT.repeatFade ^ math.max(0, n - 1))
end

local function earn(s, game: string, area: string?, raw: number, how: string): number
	s.g:SetAttribute("Attraction", area)
	local paid = Gilt.pay(s.g, s.data, raw, how)
	s.g:SetAttribute("Attraction", nil)
	s.byGame[game] = (s.byGame[game] or 0) + paid
	s.spell += paid
	s.earned += paid
	lift(s, feel(s, paid) * fade(s, game))
	return paid
end

local function give(s, game: string, amount: number, how: string): number
	local paid = Gilt.give(s.g, s.data, amount, how)
	s.byGame[game] = (s.byGame[game] or 0) + paid
	s.earned += paid
	return paid
end

-- A card on screen (a gift, the jar, an offer): counted, so a noisy stretch is felt.
local function card(s, what: string, asked: boolean?)
	s.t += TIMES.card
	if asked then
		return -- (opened by the guest: a gift from its chip, the wheel: not an interruption)
	end
	table.insert(s.cards, s.t)
	local n = 0
	for _, at in s.cards do
		if s.t - at <= 300 then
			n += 1
		end
	end
	s.cardsMax = math.max(s.cardsMax, n)
	if n > 3 then
		lift(s, -ATT.noise)
		if n >= 5 then
			complain(s, "noise", string.format("too many pop-ups: %d cards in five minutes (the last: %s)", n, what))
		end
	end
end

local function newRot(s, id: string, why: string)
	local c = Curios.byId[id]
	local rarity = if c then c.rarity else "Common"
	local had = table.find(s.rots, id) ~= nil
	table.insert(s.rots, id)
	if not had then
		lift(s, (ATT.brainrot[rarity] or 5) * s.p.novelty)
	else
		lift(s, 2)
	end
	moment(s, string.format("%s: %s (%s)%s", why, c and c.name or id, rarity, if had then ", a copy" else ""))
end

-- The Robux model: offered `key` now, with `appeal` (0 to 1: how much it answers what they feel).
local BUY_SCALE = 0.6
local function offer(s, key: string, appeal: number, why: string): boolean
	local price = robux(key)
	s.offers[key] = (s.offers[key] or 0) + 1
	if price <= 0 or price > s.budget then
		return false
	end
	-- (Enjoying it makes a guest likelier to pay; a guest about to leave won't.)
	local mood = math.clamp((s.att - 20) / 60, 0, 1)
	local chance = s.p.spend * appeal * mood * BUY_SCALE
	if rng:n() < chance then
		s.budget -= price
		s.spent += price
		table.insert(s.bought, string.format("%s (R$%d)", ProductConfig.byKey[key].Name, price))
		moment(s, string.format("BOUGHT %s for R$%d (%s)", ProductConfig.byKey[key].Name, price, why))
		return true
	end
	return false
end

---------------------------------------------------------------------------------------------------
-- The games (each moves the guest's clock and pays as the house pays)
---------------------------------------------------------------------------------------------------
-- (Attention drains through a long activity too: a forward helper the long games call.)
local fatigueOf
function upkeepDrain(s, dt: number)
	lift(s, -ATT.drain * s.p.boredom * fatigueOf(s) * dt / 60)
end

local GAMES = {}

GAMES.luxe = function(s)
	local p = s.p
	local pool = {}
	for _, piece in LuxePlan.Pieces do
		if (piece.wing or 1) <= s.wing then
			table.insert(pool, piece)
		end
	end
	local take = math.clamp(2 + math.floor(p.skill * 3 + rng:n()), 1, 3 + s.bag)
	local bag = {}
	s.t += 10
	for _ = 1, take do
		local piece = pool[rng:int(math.max(1, #pool - 12), #pool)]
		table.insert(bag, piece)
		s.t += TIMES.luxePiece * p.pace
		-- (Build 133) Caught twice without banking: a second wind (noticed more slowly till they bank).
		local wind = if s.caughtRun >= LUXE.secondWindAfter then LUXE.secondWind else 1
		if rng:n() < TIMES.luxeCaught * (1.6 - p.skill) * #bag / wind then
			s.caught += 1
			s.caughtRun += 1
			s.t += 15
			lift(s, -ATT.caught * (1.2 - p.skill))
			if s.caughtRun >= 2 then
				lift(s, -5)
				complain(s, "caught", "caught twice in a row in Steal a Luxe and lost the whole bag both times")
			end
			moment(s, string.format("caught in Steal a Luxe with %d pieces: the bag lost", #bag))
			return
		end
	end
	s.caughtRun = 0
	s.t += TIMES.luxeEscape * p.pace
	local raw = 0
	for _, piece in bag do
		raw += LuxePlan.pieceGilt(piece.worth)
	end
	local paid = earn(s, "luxe", "luxe", raw, "Steal a Luxe")
	s.runs += 1
	s.quest("luxeBank", 1)
	s.quest("luxeWorth", raw * 5)
	moment(s, string.format("banked a %d-piece haul: +%s Gilt", #bag, Fortune.format(paid)))
	-- (The first upgrade, a bigger bag, as soon as it's affordable: the goal card points at it.)
	if s.bag == 0 and s.data.gilt >= 1500 * 10 then
		s.data.gilt -= 1500 * 10
		s.bag = 1
		lift(s, 4)
		moment(s, "bought a bigger bag (first upgrade)")
	end
end

GAMES.basement = function(s)
	local p = s.p
	for _ = 1, 4 do
		local n = s.stage + 1
		local stageT = (TIMES.stage + TIMES.stageSlow * (1 - p.skill)) * p.pace * (1 + n / 48)
		local falls = 0
		while falls < 6 and rng:n() < (0.12 + 0.45 * (1 - p.skill)) * (0.6 + n / 40) do
			falls += 1
		end
		s.falls += falls
		s.t += stageT + falls * TIMES.fall
		lift(s, -ATT.fall * falls)
		if falls >= 3 then
			lift(s, -ATT.rage)
			s.stuck += 1
			complain(s, "basement", string.format("Basement stage %d took %d falls", n, falls))
			-- (The skip is offered after three falls on a stage, at the house's own Robux price.)
			card(s, "Basement skip")
			offer(s, "basementSkip", 0.5, "stuck on a stage")
		end
		s.stage = n
		local paid = earn(s, "basement", "basement", Basement.stageRaw(n), "The Maison Basement")
		moment(s, string.format("Basement checkpoint %d: +%s Gilt%s", n, Fortune.format(paid), if falls > 0 then string.format(" (%d falls)", falls) else ""))
		if n >= BasementPlan.STAGES then
			local chest = give(s, "basement", Fortune.scaled(800), "The Treasury")
			lift(s, ATT.clear)
			s.quest("basementClear", 1)
			moment(s, string.format("the Treasury: +%s Gilt", Fortune.format(chest)))
			s.stage = 0
			break
		end
	end
	s.runs += 1
end

GAMES.gala = function(s)
	local p = s.p
	local correct = 0
	for _ = 1, 10 do
		if rng:n() < 0.4 + 0.5 * p.skill then
			correct += 1
		end
	end
	local raw = correct * GalaRules.REWARDS.triviaCorrect
	if p.skill + rng:n() * 0.6 > 1 then
		raw += GalaRules.REWARDS.triviaWin
		lift(s, 4)
	end
	local cap = GalaRules.REWARDS.dailyGilt
	local before = raw
	raw = math.max(0, math.min(raw, cap - s.galaRaw))
	if before > 0 and raw == 0 then
		complain(s, "galacap", "Luxury Trivia stopped paying (the Ballroom's day cap)")
	end
	s.galaRaw += raw
	s.t += TIMES.round * p.pace
	s.quest("trivia", 1)
	local paid = if raw > 0 then earn(s, "gala", "gala", raw, "Luxury Trivia") else 0
	moment(s, string.format("Luxury Trivia, %d right: +%s Gilt", correct, Fortune.format(paid)))
end

GAMES.race = function(s)
	local p = s.p
	local score = p.skill + rng:n() * 0.6
	local place = 1
	for _ = 1, 3 do
		if rng:n() * 1.3 > score then
			place += 1
		end
	end
	s.t += TIMES.raceWait * p.pace
	s.waited += TIMES.raceWait * p.pace
	lift(s, -ATT.waitDrain * TIMES.raceWait * p.pace / 60)
	s.t += TIMES.race * (1.3 - 0.3 * p.skill) * p.pace
	local c = Config.data.GrandPrix
	local raw = c.prizes[place] or c.finishGilt
	local paid = earn(s, "race", nil, raw, "Grand Prix")
	s.quest("race", 1)
	if place == 1 then
		lift(s, ATT.raceWin)
		s.quest("raceWin", 1)
	end
	moment(s, string.format("Grand Prix, place %d: +%s Gilt", place, Fortune.format(paid)))
end

GAMES.tables = function(s)
	local p = s.p
	-- (A banked run at a Salon table: its points by skill, paid by Scoring.giltForRun.)
	local points = math.floor((3000 + 11000 * p.skill) * (0.85 + 0.3 * rng:n()))
	s.t += TIMES.tableRun * p.pace
	local paid = earn(s, "tables", nil, Scoring.giltForRun(points) * Fortune.gameScale("tables"), "Banked run")
	s.quest("rounds", 3)
	s.quest("file", 12)
	s.runs += 1
	moment(s, string.format("a banked run at a Salon table (%d points): +%s Gilt", points, Fortune.format(paid)))
end

GAMES.executive = function(s)
	local p = s.p
	if s.t < s.heistAt then
		-- (Not open yet: the guest waits in the lift hall if it's close, else plays Steal a Luxe.)
		if s.heistAt - s.t <= TIMES.executiveJoinWait then
			local w = s.heistAt - s.t
			s.t = s.heistAt
			s.waited += w
			lift(s, -ATT.waitDrain * w / 60)
		else
			return GAMES.luxe(s)
		end
	end
	s.heistAt = s.t + 3600
	-- (Its parts are timed: the maze and the showdown end when their clocks run out, so a heist
	-- never runs past the sum of shared/Executive.Timing however slow the guest.)
	local T = ExecPlan.Timing
	local most = 0
	for _, v in T do
		most += v
	end
	local u = p.skill
	-- The maze, played against its clock: the guest's group finds clues at its own pace; a slow
	-- one gets the tips from the inside at their shares of the clock (shared/Executive.Tips).
	local mazeNeed = 600 * p.pace * (1.35 - 0.7 * u) * (0.85 + 0.3 * rng:n())
	local own, tips, mazeT = 0, 0, nil
	for sec = 5, T.maze, 5 do
		while ExecPlan.Tips[tips + 1] and sec >= T.maze * ExecPlan.Tips[tips + 1] do
			tips += 1
		end
		own = math.min(#ExecPlan.Clues - tips, math.floor(#ExecPlan.Clues * sec / mazeNeed))
		if own + tips >= #ExecPlan.Clues then
			mazeT = sec
			break
		end
	end
	local showNeed = 300 * p.pace * (1.35 - 0.7 * u) * (0.85 + 0.3 * rng:n())
	local t
	if mazeT then
		t = T.descent + T.hall + mazeT + T.treasure * 0.8 + T.toLift + T.surprise + math.min(showNeed, T.showdown) + 30 + T.results
	else
		t = T.descent + T.hall + T.maze + T.results
	end
	moment(s, "Executive Suite: the lift goes down")
	if tips > 0 then
		moment(s, string.format("Executive Suite: %d tip%s from the inside", tips, if tips == 1 then "" else "s"))
	end
	-- (Something happens every couple of minutes inside: seven clues, the vault, his treasury, the
	-- bodyguards' waves; a maze lost on its clock is clues and the long wait.)
	local beats = if mazeT then { "a clue", "a clue", "a clue", "a clue", "the vault opens", "his treasury", "the showdown", "the bodyguards' wave" } else { "a clue", "a clue", "a clue", "the clock" }
	for _, beat in beats do
		s.t += t / (#beats + 1)
		lift(s, if beat == "the clock" then -1 else 1.5)
		upkeepDrain(s, t / (#beats + 1))
		s.drained = (s.drained or 0) + t / (#beats + 1)
		moment(s, "Executive Suite: " .. beat)
	end
	s.t += t / (#beats + 1)
	local R = ExecPlan.Rewards
	local base = R.clue * math.min(own, math.clamp(math.floor(u * 2.2 + rng:n() * 0.8), 0, 3))
	if mazeT then
		base += R.vault
		if rng:n() < 0.4 + 0.5 * u then
			base += R.quiet
		end
		base += math.floor(ExecPlan.TREASURE_BASE * math.clamp(0.25 + 0.65 * u + (rng:n() - 0.5) * 0.2, 0.05, 1))
	end
	local won = mazeT ~= nil and showNeed < T.showdown and rng:n() < 0.45 + 0.5 * u
	if won then
		base += R.point * math.floor(1 + 3 * u) + R.complete + R.extract + ExecPlan.fastBonus(R.showdownFast, 240 + 200 * (1 - u), R.showFastFrom, R.showFastTo)
		base = math.max(base, R.least)
	end
	base = math.min(base, R.cap)
	local paid = give(s, "executive", ExecPlan.scaled(base), "The Executive Suite")
	lift(s, feel(s, paid))
	if won then
		lift(s, ATT.heistWon)
		s.quest("executiveWin", 1)
		moment(s, string.format("beat the Executive: +%s Gilt", Fortune.format(paid)))
	else
		lift(s, -ATT.heistLost)
		moment(s, string.format("he held the Suite: kept +%s Gilt", Fortune.format(paid)))
	end
	if not mazeT then
		complain(s, "heistlong", string.format("ran out of time in the heist's maze: %d minutes for a few clues", math.floor(t / 60)))
	elseif t >= most * 0.95 or showNeed >= T.showdown then
		complain(s, "heistlong", string.format("the heist ran to its clocks: %d minutes", math.floor(t / 60)))
	end
end

local LIST = { "luxe", "basement", "gala", "race", "executive", "tables" }

-- What the guest plays next.
local function choose(s): string
	local p = s.p
	if p.plan == "switch" then
		if not s.current or s.t >= s.switchAt then
			s.switchAt = s.t + 180
			local pick = LIST[rng:int(1, 5)]
			if pick == "executive" then
				pick = "luxe"
			end
			s.current = pick
		end
		return s.current
	end
	if p.plan == "follow" and not s.followedDone then
		-- (The goal card: Steal a Luxe first, then the first upgrade (a bag), then the Basement.)
		if (s.plays.luxe or 0) < 2 or s.bag == 0 then
			return "luxe"
		end
		s.followedDone = true
		return "basement"
	end
	-- What feels best now: their taste, faded by repetition, lifted by the Hot Spot and by what's new.
	local best, bestScore = "luxe", -1
	local hot = HotSpot.at(simNow).id
	for _, game in LIST do
		local like = (p.likes and p.likes[game]) or 0.4
		local score = like * fade(s, game) + (if game == hot then 0.15 else 0) + (if not s.seen[game] then 0.2 * p.novelty else 0) + rng:n() * 0.25
		if game == "executive" and s.heistAt - s.t > TIMES.executiveJoinWait then
			score = -1 -- (not open: nothing to join yet)
		end
		if score > bestScore then
			best, bestScore = game, score
		end
	end
	return best
end

---------------------------------------------------------------------------------------------------
-- The house around the games: gifts, the wheel, commissions, the squad's jar, places, Ascension
---------------------------------------------------------------------------------------------------
fatigueOf = function(s): number
	-- (Builds over a long visit: twice as fast after an hour.)
	return (if s.p.age and s.p.age < 10 then 1.15 else 1) * (1 + s.t / 3600)
end

local function upkeep(s, dt: number)
	-- The squad's jar fills (its cap: so many hours of the rate).
	local rate = squadRate(s)
	if rate > 0 then
		s.jar = math.min(s.jar + rate * dt / 3600, rate * BrainrotList.JAR_HOURS)
	end
	s.giftSeconds += dt
	-- The play measure: a spell closes every five minutes.
	if s.t - s.spellFrom >= IncomeRules.spellSeconds() then
		s.data.income.play = IncomeRules.blend(s.data.income.play, s.spell, s.t - s.spellFrom)
		s.spell, s.spellFrom = 0, s.t
	end
	-- Attention drains with the time that passed (a long game drained as it went).
	lift(s, -ATT.drain * s.p.boredom * fatigueOf(s) * math.max(0, dt - (s.drained or 0)) / 60)
	s.drained = 0
end

local function house(s)
	-- The house's own events, on their real clocks (the same moment in every server).
	if s.p.plan ~= "afk" then
		-- The Hot Spot moves every twenty minutes: a banner, something new to chase.
		local _, idx = HotSpot.at(simNow)
		if s.hotIdx ~= nil and s.hotIdx ~= idx then
			lift(s, 1.5 * s.p.novelty)
			moment(s, "the Hot Spot moved: " .. HotSpot.at(simNow).id)
		end
		s.hotIdx = idx
		-- Showtime (twenty past and ten to): a banner calls everyone to a party game.
		local slot = Showtime.slotOf(simNow)
		if Showtime.isOpen(simNow) and s.showtime ~= slot then
			s.showtime = slot
			card(s, "the Showtime banner")
			local like = (s.p.likes and s.p.likes.gala) or 0.4
			if rng:n() < 0.35 + 0.5 * like then
				s.t += TIMES.travel * s.p.pace
				lift(s, 5)
				GAMES.gala(s)
				local paid = earn(s, "events", nil, Config.data.Showtime.gilt, "Showtime")
				moment(s, string.format("joined Showtime with the whole server: +%s Gilt", Fortune.format(paid)))
			end
		end
		-- The Hourly Drop (on the hour, open fifteen minutes): its case in the Foyer, once an hour.
		local hour = HourlyDrop.hourOf(simNow)
		if HourlyDrop.isOpen(simNow) and s.drop ~= hour then
			s.drop = hour
			card(s, "the Hourly Drop")
			s.t += TIMES.travel * s.p.pace
			local paid = Gilt.payBoosted(s.g, s.data, Config.data.HourlyDrop.gilt, "The Hourly Drop", "hourlyDrop")
			s.byGame.events = (s.byGame.events or 0) + paid
			s.earned += paid
			lift(s, 4 + feel(s, paid, 0.6))
			moment(s, string.format("opened the Hourly Drop: +%s Gilt and its piece", Fortune.format(paid)))
		end
	end
	-- Play gifts: the chip says one's ready; they open it.
	for i, g in GiftLadder.Ladder do
		if not s.gifts[i] and GiftLadder.ready(i, s.giftSeconds) then
			s.gifts[i] = true
			s.giftsOpened += 1
			card(s, "a play gift", true)
			s.t += TIMES.gift
			lift(s, ATT.gift)
			if g.kind == "gilt" then
				local paid = give(s, "gifts", IncomeRules.hours(hourly(s), (g.minutes or 0) / 60, g.floor or 0), "Play gift")
				lift(s, feel(s, paid, 0.6))
				moment(s, string.format("play gift %d (%s): +%s Gilt", i, g.name, Fortune.format(paid)))
			elseif g.kind == "box" then
				local id = LuckyBoxes.pick(g.box or "gilded", rng:n(), rng:n())
				if id then
					newRot(s, id, "play gift " .. i .. ", " .. g.name)
				end
			elseif g.kind == "overtime" then
				s.overtimeUntil = s.t + (g.seconds or 600)
				moment(s, string.format("play gift %d: %s", i, g.name))
			else
				moment(s, string.format("play gift %d: %s", i, g.name))
			end
			-- (The panel shows "Open every gift now" while gifts are left: a glance at the price.)
			if i >= 3 and i <= 6 and not s.giftOffer then
				s.giftOffer = true
				local wait = GiftLadder.wait(s.gifts, s.giftSeconds) or 0
				offer(s, "playGiftsAll", if wait > 600 then 0.3 else 0.15, "the next gift's a while away")
			end
		end
	end
	-- The Gilded Wheel: the free spin, once they've seen the chip (after their first gift).
	if s.giftsOpened >= 1 and (not s.wheelFree or s.spins > 0) then
		local use = if not s.wheelFree then "free" else "held"
		if use == "free" then
			s.wheelFree = true
		else
			s.spins -= 1
		end
		card(s, "the wheel", true)
		s.t += TIMES.spin
		local i = WheelRules.pick(rng:n())
		local prize = WheelRules.Prizes[i]
		s.spun += 1
		lift(s, ATT.spin)
		if prize.kind == "gilt" then
			local paid = give(s, "wheel", IncomeRules.hours(hourly(s), (prize.minutes or 0) / 60, prize.floor or 0), "Gilded Wheel")
			lift(s, feel(s, paid, 0.7))
			if prize.jackpot then
				lift(s, ATT.jackpot)
			end
			moment(s, string.format("the wheel (%s): %s, +%s Gilt", use, prize.name, Fortune.format(paid)))
		elseif prize.kind == "box" then
			local id = LuckyBoxes.pick("gilded", rng:n(), rng:n())
			if id then
				newRot(s, id, "the wheel's Gilded Box")
			end
		else
			if prize.kind == "xp" then
				complain(s, "wheelxp", "the free spin gave only XP")
			end
			moment(s, string.format("the wheel (%s): %s", use, prize.name))
		end
		-- (The pack is shown on the wheel's panel, where paid random items are allowed.)
		if not s.wheelOffered then
			s.wheelOffered = true
			if offer(s, "wheelSpins5", if prize.jackpot then 0.45 else 0.15, "liked the spin") then
				s.spins += 5
			end
		end
	end
	-- The squad's jar: full, its card (Collect; the Butler once a session).
	local rate = squadRate(s)
	if rate > 0 and s.butler and s.jar >= 1 then
		local paid = give(s, "squad", math.floor(s.jar), "The Butler")
		s.jar = 0
		s.squadPaid += paid
	elseif rate > 0 and s.jar >= rate * BrainrotList.JAR_HOURS * 0.999 then
		s.jarFull += 1
		card(s, "the tip jar is full")
		local paid = give(s, "squad", math.floor(s.jar), "Brainrots")
		s.jar = 0
		s.squadPaid += paid
		lift(s, feel(s, paid, 0.8))
		moment(s, string.format("the tip jar was full: collected +%s Gilt", Fortune.format(paid)))
		if not s.butlerOffered then
			s.butlerOffered = true
			if offer(s, "butler", 0.35, "the jar keeps filling") then
				s.butler = true
			end
		end
	elseif rate > 0 and s.t - s.lastCollect >= 900 and s.jar > 0 then
		-- (Every quarter of an hour or so they collect from the Collection's key.)
		s.lastCollect = s.t
		local paid = give(s, "squad", math.floor(s.jar), "Brainrots")
		s.jar = 0
		s.squadPaid += paid
		lift(s, feel(s, paid, 0.5))
		moment(s, string.format("collected the squad's jar: +%s Gilt", Fortune.format(paid)))
	end
	-- A squad place, Gilt only, when affordable (their squad is full and a brainrot waits).
	local nextPlace = BrainrotList.nextPlacePrice(s.places)
	local distinct = {}
	for _, id in s.rots do
		distinct[id] = true
	end
	local count = 0
	for _ in distinct do
		count += 1
	end
	if nextPlace and count > BrainrotList.SLOTS + s.places and s.data.gilt >= nextPlace then
		s.data.gilt -= nextPlace
		s.places += 1
		lift(s, ATT.place)
		moment(s, string.format("bought a squad place for %s Gilt", Fortune.format(nextPlace)))
	end
	-- Ascension, Gilt only: they ascend when they can (the toast tells them).
	local price = AscRules.price(s.asc + 1)
	if price and s.data.gilt >= price then
		s.data.gilt -= price
		s.asc += 1
		s.t += TIMES.asc
		lift(s, ATT.ascend)
		moment(s, string.format("ASCENDED to %s (%s): -%s Gilt", AscRules.numeral(s.asc), AscRules.multText(AscRules.mult(s.asc)), Fortune.format(price)))
	end
end

-- The three Evening Commissions (the house's own for the evening, with the house's pay).
local function makeQuests(s)
	s.goals = {}
	for i, g in Commissions.evenings(simNow) do
		s.goals[i] = { g = g, n = 0, done = false }
	end
	s.quest = function(kind: string, amount: number)
		for _, q in s.goals do
			if not q.done and q.g.kind == kind then
				q.n += amount
				if q.n >= q.g.target then
					q.done = true
					s.questsDone += 1
					local reward = Commissions.reward(false, false)
					local owed = IncomeRules.hours(hourly(s), Commissions.hours(false, false), 0)
					local paid = give(s, "quests", math.max(reward, owed), "The Evening Commission")
					lift(s, ATT.quest + feel(s, paid, 0.6))
					card(s, "a commission done")
					moment(s, string.format("Evening Commission done (%s): +%s Gilt", q.g.text, Fortune.format(paid)))
					local all = true
					for _, other in s.goals do
						all = all and other.done
					end
					if all then
						lift(s, ATT.trio)
						s.spins += 1 -- (all three: a wheel spin)
						moment(s, "all three Evening Commissions: a wheel spin")
					end
				end
			end
		end
	end
end

local function shop(s)
	local want
	for _, item in SHELF do
		if not s.boughtGilt[item.id] and item.price <= s.data.gilt * (if s.p.shopper then 0.6 else 0.25) then
			want = item
		end
	end
	if want then
		s.data.gilt -= want.price
		s.boughtGilt[want.id] = true
		s.cosmetics += 1
		lift(s, ATT.cosmetic * (if s.p.shopper then 1.6 else 1))
		moment(s, string.format("bought %s for %s Gilt", want.name, Fortune.format(want.price)))
		s.t += TIMES.shop
	end
end

---------------------------------------------------------------------------------------------------
-- The evening
---------------------------------------------------------------------------------------------------
local guests = {}
for i, p in PEOPLE do
	local g = H.guest(p.name, 13300 + i)
	local data = profiles[g].Data
	data.gilt = if p.back then p.back.gilt else 0
	data.income = { play = if p.back then 60000 * p.skill else 0 }
	local s = {
		p = p,
		g = g,
		data = data,
		t = 0,
		att = ATT.start[p.source] or 60,
		ends = (p.minutes or 75) * 60,
		moments = { 0 },
		log = {},
		byGame = {},
		plays = {},
		seen = {},
		said = {},
		complaints = {},
		cards = {},
		cardsMax = 0,
		offers = {},
		bought = {},
		boughtGilt = {},
		budget = p.budget,
		spent = 0,
		earned = 0,
		spell = 0,
		spellFrom = 0,
		stage = 0,
		galaRaw = 0,
		wing = if p.back then 3 else 1,
		bag = if p.back then 3 else 0,
		heistAt = rng:int(0, 3300),
		rots = {},
		places = if p.back then p.back.places else 0,
		asc = if p.back then p.back.asc else 0,
		jar = 0,
		lastCollect = 0,
		squadPaid = 0,
		gifts = {},
		giftSeconds = 0,
		giftsOpened = 0,
		spins = 0,
		spun = 0,
		questsDone = 0,
		caught = 0,
		caughtRun = 0,
		falls = 0,
		stuck = 0,
		waited = 0,
		runs = 0,
		cosmetics = 0,
		jarFull = 0,
		switchAt = 0,
		left = nil,
		why = nil,
		curve = {},
	}
	for _, id in (if p.back then p.back.rots else {}) do
		table.insert(s.rots, id)
	end
	byPlayer[g] = s
	makeQuests(s)
	table.insert(guests, s)
end

-- A new guest's first minute (FirstSteps): load, the opening, the Home Screen, the welcome gift and
-- its first Gilt, then the goal card. A returning guest loads and is in.
for _, s in guests do
	local p = s.p
	local wait = TIMES.load * p.pace
	if p.source ~= "returning" then
		wait += TIMES.intro + TIMES.title
	end
	s.t += wait
	s.waited += wait
	lift(s, -ATT.waitDrain * wait / 60)
	s.firstControl = s.t
	if p.source ~= "returning" then
		s.t += TIMES.giftPick * p.pace
		local id = ({ "croissantino", "pigeonetto", "bananino" })[rng:int(1, 3)]
		newRot(s, id, "the welcome gift")
		-- (Its jar starts with an hour of its earning: the first Gilt, collected at once.)
		local starter = give(s, "squad", math.floor(squadRate(s)), "Brainrots")
		s.squadPaid += starter
		s.t += TIMES.collectFirst
		lift(s, feel(s, starter))
		moment(s, string.format("the welcome gift's first Gilt: +%s", Fortune.format(starter)))
		s.firstReward = s.t
		if p.tour then
			s.t += TIMES.tour * p.pace
			lift(s, -ATT.drain * 0.5 * TIMES.tour / 60)
			moment(s, "took the Concierge's tour")
		end
	else
		s.firstReward = s.t
		moment(s, "Welcome back: the squad's jar while away")
	end
	if s.firstControl > 45 and (p.source == "tiktok" or p.source == "reddit" or p.source == "youtube") then
		complain(s, "slowstart", string.format("%d seconds from joining to playing", math.floor(s.firstControl)))
	end
end

while true do
	local s
	for _, x in guests do
		if not x.left and x.t < x.ends and (not s or x.t < s.t) then
			s = x
		end
	end
	if not s then
		break
	end
	simNow = START + s.t
	local before = s.t
	if s.p.plan == "afk" then
		s.t += 300
		moment(s, "still away from the keyboard (the squad earns)")
		-- (AFK: away from the screen, so attention barely matters; they stay while the squad earns.)
		s.att = math.max(s.att, 40)
	else
		local game = choose(s)
		s.t += TIMES.travel * s.p.pace
		s.waited += TIMES.travel * s.p.pace
		lift(s, -ATT.waitDrain * 0.5 * TIMES.travel * s.p.pace / 60)
		if not s.seen[game] then
			s.seen[game] = true
			lift(s, ATT.newGame * s.p.novelty)
		end
		s.plays[game] = (s.plays[game] or 0) + 1
		GAMES[game](s)
		-- (Double Gilt's card: once a session, after a couple of banked runs.)
		if s.runs >= 3 and not s.doubleOffered and not s.data.doubleGilt then
			s.doubleOffered = true
			card(s, "Double Gilt")
			if offer(s, "doubleGilt", 0.25 * s.p.greed, "more Gilt from every run") then
				s.data.doubleGilt = true
			end
		end
		-- (The Introduction's card: a new guest's first week, after their first banked run.)
		if s.runs >= 1 and not s.introOffered and s.p.source ~= "returning" then
			s.introOffered = true
			card(s, "The Introduction")
			offer(s, "introduction", if s.p.shopper then 0.55 else 0.3, "a cheap welcome pack")
		end
		shop(s)
	end
	upkeep(s, s.t - before)
	house(s)
	-- The longest stretch with nothing happening.
	local last = s.moments[#s.moments - 1] or 0
	if s.p.plan ~= "afk" and s.t - last > 300 then
		complain(s, "gap", string.format("%.1f minutes with nothing happening", (s.t - last) / 60))
	end
	while #s.curve < math.floor(s.t / 900) do
		table.insert(s.curve, math.floor(s.att + 0.5))
	end
	if s.att <= ATT.LEAVE and s.p.plan ~= "afk" then
		s.left = s.t
		-- (Why: what drained them most lately.)
		local recent = s.complaints[#s.complaints]
		s.why = if recent and s.t - recent.at < 600 then recent.text else "got bored: nothing new for a while"
		moment(s, "LEFT: " .. s.why)
	end
end

---------------------------------------------------------------------------------------------------
-- The report
---------------------------------------------------------------------------------------------------
local lines = {}
local function out(fmt, ...)
	local line = string.format(fmt, ...)
	table.insert(lines, line)
	print(line)
end
local function stayed(s): number
	return math.min(s.left or s.ends, s.ends) / 60
end
out("PLAYTEST 75: 20 guests, one server, up to 75 minutes each (Build %d). A MODEL of people on the house's real systems.", module("ReplicatedStorage", "Shared", "Build").number)
out("%-4s %-3s %-38s %-8s %6s %10s %4s %4s %4s %4s %5s %-14s %s", "who", "age", "kind of player", "device", "stayed", "earned", "game", "gift", "spin", "qst", "R$", "attention@15m", "why they left / bought")
local total, spentAll, full, n = 0, 0, 0, 0
local bySource = {}
for _, s in guests do
	local mins = stayed(s)
	local games = 0
	for _ in s.seen do
		games += 1
	end
	total += mins
	spentAll += s.spent
	n += 1
	if not s.left and s.ends >= SESSION then
		full += 1
	end
	local src = bySource[s.p.source] or { mins = 0, n = 0, spent = 0 }
	src.mins += mins
	src.n += 1
	src.spent += s.spent
	bySource[s.p.source] = src
	out("%-4s %-3d %-38s %-8s %5.0fm %10s %4d %4d %4d %4d %5d %-14s %s", s.p.name, s.p.age, string.sub(s.p.who, 1, 38), s.p.device, mins, Fortune.format(s.earned), games, s.giftsOpened, s.spun, s.questsDone, s.spent, table.concat(s.curve, ","), if s.left then "left: " .. s.why else (if #s.bought > 0 then "bought " .. table.concat(s.bought, ", ") else "stayed to the end"))
end
out("")
out("Average stay: %.1f of %d minutes; %d of %d stayed the whole session; Robux (modelled): %d in all, %.0f a guest.", total / n, SESSION / 60, full, n, spentAll, spentAll / n)
for _, src in { "tiktok", "reddit", "youtube", "search", "friend", "returning" } do
	local b = bySource[src]
	if b then
		out("  %-9s %d guests, %.1f minutes on average, R$%d", src, b.n, b.mins / b.n, b.spent)
	end
end
out("")
out("Gilt from each source, all guests together:")
local byGame = {}
for _, s in guests do
	for k, v in s.byGame do
		byGame[k] = (byGame[k] or 0) + v
	end
end
for _, k in { "luxe", "basement", "executive", "gala", "race", "tables", "squad", "gifts", "wheel", "quests", "events" } do
	out("  %-10s %14s", k, Fortune.format(byGame[k] or 0))
end
out("")
out("What the guests said (each once a guest; most common first):")
local said = {}
for _, s in guests do
	for _, c in s.complaints do
		local e = said[c.key] or { n = 0, who = {}, text = c.text }
		e.n += 1
		table.insert(e.who, s.p.name)
		said[c.key] = e
	end
end
local keys = {}
for k in said do
	table.insert(keys, k)
end
table.sort(keys, function(a, b)
	return said[a].n > said[b].n
end)
for _, k in keys do
	out("  %2d x %-10s e.g. \"%s\" (%s)", said[k].n, k, said[k].text, table.concat(said[k].who, ", "))
end
out("")
out("Offers shown and bought (modelled):")
local shownN, boughtN = {}, {}
for _, s in guests do
	for k, v in s.offers do
		shownN[k] = (shownN[k] or 0) + v
	end
	for _, b in s.bought do
		boughtN[b] = (boughtN[b] or 0) + 1
	end
end
for k, v in shownN do
	out("  %-14s shown %d times (R$%d)", k, v, robux(k))
end
for k, v in boughtN do
	out("  bought: %s x%d", k, v)
end
local most = 0
for _, s in guests do
	most = math.max(most, s.cardsMax)
end
out("  the most cards any guest saw in five minutes: %d", most)
out("")
out("Each guest's visit (minute, [attention], what happened):")
for _, s in guests do
	out("[%s] %d, %s (%s, %s)", s.p.name, s.p.age, s.p.who, s.p.source, s.p.device)
	for i = 1, math.min(#s.log, 22) do
		out("   %s", s.log[i])
	end
	if #s.log > 22 then
		out("   ... %d more", #s.log - 22)
		out("   %s", s.log[#s.log])
	end
end

check("every guest's Gilt is whole, finite and never below zero", (function()
	for _, s in guests do
		local g = s.data.gilt
		if type(g) ~= "number" or g ~= g or g < 0 or g == math.huge then
			return false
		end
	end
	return true
end)())
check("every guest who plays has something happen in their first minute and a half", (function()
	for _, s in guests do
		if s.firstReward > 90 then
			return false
		end
	end
	return true
end)())

pcall(function()
	require("@lune/fs").writeFile("tests/playtest75.out.txt", table.concat(lines, "\n") .. "\n")
end)
H.finish()
