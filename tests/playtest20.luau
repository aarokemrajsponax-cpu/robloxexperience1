--!nocheck
-- (Build 113) A playtest of twenty kinds of guest in one server for an hour: who they are, what they
-- choose to play, how good they are at it, how long they stay. It runs the house's real server
-- economy for every reward they earn: Gilt and its boosts (the Hot Spot, the day's soft cap),
-- the Grand Tour's stamps and pay, the Basement's checkpoint Gilt, Steal a Luxe's haul Gilt, the
-- Ballroom's daily cap, the Grand Prix's purses, the Executive's prize, the brainrot squad's jar,
-- and the Boutique's real prices.
--
-- What it can't run is a person: how long a stage, a heist or a race takes them, how often they
-- fall or get caught. Those are estimates, written below (TIMES), from the house's own figures
-- where it has them (the Basement's 16-minute "quick" badge, the Grand Prix's gather and race
-- length). So it measures pacing: Gilt a minute, the longest stretch without anything happening,
-- what each guest can afford and when, how much of the house they saw, who hit the soft cap. It is
-- not a substitute for real players.
--
-- Usage (from the repo root):  rojo sourcemap default.project.json -o sourcemap.json
--                              lune run tests/playtest20.luau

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
-- (The house as it ships: every reward at its x10 Gilt scale. The other suites test at 1.)
Config.data.Gilt.payoutScale = 10
Config.data.HotSpot.enabled = true -- (the harness turns it off for the other suites)
local Fortune = module("ReplicatedStorage", "Shared", "Fortune")
local HotSpot = module("ReplicatedStorage", "Shared", "HotSpot")
local TourRules = module("ReplicatedStorage", "Shared", "GrandTour")
local LuxePlan = module("ReplicatedStorage", "Shared", "Luxe")
local BasementPlan = module("ReplicatedStorage", "Shared", "Basement")
local Wardrobe = module("ReplicatedStorage", "Shared", "Wardrobe")
local BrainrotList = module("ReplicatedStorage", "Shared", "Brainrots")
local GalaRules = module("ReplicatedStorage", "Shared", "Gala")
local ExecPlan = module("ReplicatedStorage", "Shared", "Executive")
local Gilt = module("ServerScriptService", "Server", "Gilt")
local GrandTour = module("ServerScriptService", "Server", "GrandTour")
local Basement = module("ServerScriptService", "Server", "Attractions", "Basement")
local Shop = module("ServerScriptService", "Server", "Shop")

-- The evening's clock (the Hot Spot turns on it).
local START = 1800000000 + 7 * 60
local simNow = START
Gilt.hotspot = function(player)
	return HotSpot.bonusIn(player:GetAttribute("Attraction"), simNow)
end
GrandTour.today = function()
	return 20833
end

-- A seeded generator: the same evening every run.
local rng = { state = 113 }
function rng:n()
	self.state = (self.state * 1103515245 + 12345) % 2147483648
	return self.state / 2147483648
end
function rng:int(a, b)
	return a + math.floor(self:n() * (b - a + 1))
end

---------------------------------------------------------------------------------------------------
-- How long things take a guest (seconds), by skill (0 to 1) and pace (1: a confident desktop
-- player; above 1: slower, as on a phone or for a younger player). Estimates.
---------------------------------------------------------------------------------------------------
local TIMES = {
	luxePiece = 18, -- walk to a plinth and hold Take
	luxeEscape = 35, -- out to the getaway car
	luxeCaught = 0.05, -- chance a guard catches them, per piece carried (less with skill)
	stage = 26, -- a Basement stage for the best (the 16-minute badge is 30 a stage)
	stageSlow = 40, -- a stage's extra for the least skilled
	fall = 15, -- back from a pit
	round = 150, -- a Ballroom party game, start to end
	raceWait = 50, -- the Grand Prix's gathering
	race = 100, -- the race itself
	executive = 1260, -- (Build 115) the hourly heist, lift to lift
	travel = 25, -- getting from one game to the next
	shop = 40, -- a look round the Boutique
}

---------------------------------------------------------------------------------------------------
-- The guests
---------------------------------------------------------------------------------------------------
type Persona = {
	name: string,
	who: string,
	minutes: number,
	skill: number,
	pace: number,
	gilt: number,
	plan: string,
	likes: { string }?,
	wing: number,
	shops: string, -- "cheap" (the first thing they can afford), "save" (one big piece), "never"
	invites: number?,
	rots: { string }?,
	joinAt: number?,
	afk: number?,
}
local PEOPLE: { Persona } = {
	{ name = "Nia", who = "9, first visit, curious", minutes = 25, skill = 0.25, pace = 1.4, gilt = 0, plan = "follow", wing = 1, shops = "cheap" },
	{ name = "Gus", who = "the grinder: the Basement, again and again", minutes = 60, skill = 0.7, pace = 1, gilt = 15000, plan = "fixed", likes = { "basement" }, wing = 2, shops = "save" },
	{ name = "Cleo", who = "collector: deep Luxe hauls, shops a lot", minutes = 50, skill = 0.6, pace = 1, gilt = 40000, plan = "fixed", likes = { "luxe" }, wing = 3, shops = "cheap" },
	{ name = "Sam", who = "speedrunner: Basement, fast", minutes = 45, skill = 0.95, pace = 0.85, gilt = 60000, plan = "fixed", likes = { "basement" }, wing = 2, shops = "never" },
	{ name = "Sofi", who = "social: the Ballroom's party games", minutes = 40, skill = 0.5, pace = 1, gilt = 5000, plan = "fixed", likes = { "gala" }, wing = 1, shops = "cheap" },
	{ name = "Rex", who = "racer: the Grand Prix only", minutes = 35, skill = 0.75, pace = 1, gilt = 8000, plan = "fixed", likes = { "race" }, wing = 1, shops = "cheap" },
	{ name = "Tia", who = "goal-driven: fills the Grand Tour card", minutes = 60, skill = 0.6, pace = 1, gilt = 20000, plan = "tour", wing = 2, shops = "save", invites = 1 },
	{ name = "Hal", who = "bonus hunter: always at the Hot Spot", minutes = 60, skill = 0.6, pace = 1, gilt = 20000, plan = "hot", wing = 2, shops = "save" },
	{ name = "Al", who = "AFK: parks and lets the squad earn", minutes = 60, skill = 0.3, pace = 1, gilt = 3000, plan = "afk", wing = 1, shops = "never", rots = { "croissantino", "fromaggio", "pigeonetto" } },
	{ name = "Bea", who = "boss hunter: the hourly heist, Luxe while waiting", minutes = 60, skill = 0.75, pace = 1, gilt = 50000, plan = "boss", wing = 3, shops = "save", invites = 2 },
	{ name = "Cam", who = "casual: fifteen minutes, whatever's near", minutes = 15, skill = 0.45, pace = 1.1, gilt = 2000, plan = "random", wing = 1, shops = "cheap" },
	{ name = "Wes", who = "window shopper: plays Luxe, buys when he can", minutes = 45, skill = 0.5, pace = 1, gilt = 9000, plan = "fixed", likes = { "luxe" }, wing = 1, shops = "cheap" },
	{ name = "Uma", who = "unlucky: falls and gets caught a lot", minutes = 40, skill = 0.1, pace = 1.2, gilt = 1000, plan = "random", wing = 1, shops = "cheap" },
	{ name = "Vic", who = "veteran: everything, already rich", minutes = 60, skill = 0.9, pace = 0.9, gilt = 2000000, plan = "tour", wing = 4, shops = "save", invites = 3, rots = { "dragoDorato", "moonCheese", "teacupo" } },
	{ name = "Yuki", who = "7, switches every few minutes", minutes = 30, skill = 0.2, pace = 1.5, gilt = 0, plan = "switch", wing = 1, shops = "cheap" },
	{ name = "Theo", who = "brainrot collector: Luxe and the squad", minutes = 50, skill = 0.55, pace = 1, gilt = 30000, plan = "fixed", likes = { "luxe", "gala" }, wing = 2, shops = "never", rots = { "croissantino", "teacupo" } },
	{ name = "Coco", who = "completionist: the whole Basement, then the rest", minutes = 60, skill = 0.8, pace = 1, gilt = 25000, plan = "complete", wing = 2, shops = "save" },
	{ name = "Pia", who = "party: the Ballroom, then races", minutes = 45, skill = 0.55, pace = 1, gilt = 6000, plan = "fixed", likes = { "gala", "race" }, wing = 1, shops = "cheap" },
	{ name = "Mo", who = "on a phone: Luxe and the Ballroom, slower", minutes = 40, skill = 0.5, pace = 1.35, gilt = 12000, plan = "fixed", likes = { "luxe", "gala" }, wing = 1, shops = "cheap" },
	{ name = "Rae", who = "returning: Basement and the Executive", minutes = 50, skill = 0.65, pace = 1, gilt = 80000, plan = "fixed", likes = { "basement", "executive" }, wing = 2, shops = "save", invites = 1, joinAt = 600 },
}

-- The Boutique's wardrobe for Gilt, cheapest first, at its real price (shown = charged).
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
-- One guest's evening
---------------------------------------------------------------------------------------------------
type Guest = {
	p: Persona,
	g: any,
	data: any,
	t: number,
	ends: number,
	moments: { number },
	log: { string },
	byGame: { [string]: number },
	minutesIn: { [string]: number },
	seen: { [string]: boolean },
	stage: number,
	galaRaw: number,
	invites: number,
	heistAt: number,
	bought: { string },
	firstBuy: number?,
	hotGilt: number,
	tourGilt: number,
	caught: number,
	falls: number,
	switchAt: number,
	current: string?,
	capped: boolean,
}

local function moment(s: Guest, what: string)
	table.insert(s.moments, s.t)
	if #s.log < 400 then
		table.insert(s.log, string.format("%5.1f  %s", s.t / 60, what))
	end
end

-- Paid as the house pays it, inside the game (so the Hot Spot counts there), and counted.
local function earn(s: Guest, game: string, area: string?, raw: number, how: string): number
	s.g:SetAttribute("Attraction", area)
	local plain = Gilt.quote(s.g, s.data, raw)
	local paid = Gilt.pay(s.g, s.data, raw, how)
	if area and HotSpot.bonusIn(area, simNow) > 1 then
		local was = s.g:GetAttribute("Attraction")
		s.g:SetAttribute("Attraction", nil)
		local without = Gilt.quote(s.g, s.data, raw)
		s.g:SetAttribute("Attraction", was)
		s.hotGilt += math.max(0, paid - without)
	end
	if paid < plain then
		s.capped = true
	end
	s.g:SetAttribute("Attraction", nil)
	s.byGame[game] = (s.byGame[game] or 0) + paid
	return paid
end

local function stamp(s: Guest, kind: string)
	local before = s.data.gilt
	local stop = GrandTour.note(s.g, kind)
	if stop then
		local paid = s.data.gilt - before
		s.tourGilt += paid
		moment(s, string.format("Grand Tour stamp: %s%s", stop, if paid > 0 then string.format(" (+%s Gilt)", Fortune.format(paid)) else ""))
	end
end

local GAMES = {}

GAMES.luxe = function(s: Guest): number
	local p = s.p
	local pool = {}
	for _, piece in LuxePlan.Pieces do
		if (piece.wing or 1) <= p.wing then
			table.insert(pool, piece)
		end
	end
	local take = math.clamp(2 + math.floor(p.skill * 3 + rng:n()), 1, 4)
	local bag, worth = {}, 0
	s.t += 10
	for _ = 1, take do
		local piece = pool[rng:int(math.max(1, #pool - 12), #pool)]
		table.insert(bag, piece)
		worth += piece.worth
		s.t += TIMES.luxePiece * p.pace
		moment(s, string.format("lifted %s (YOU'RE STEALING)", piece.name))
		if rng:n() < TIMES.luxeCaught * (1.6 - p.skill) * #bag then
			s.caught += 1
			s.t += 15
			moment(s, string.format("caught in Steal a Luxe with %d pieces", #bag))
			return 0
		end
	end
	s.t += TIMES.luxeEscape * p.pace
	local raw = 0
	for _, piece in bag do
		raw += LuxePlan.pieceGilt(piece.worth)
	end
	local paid = earn(s, "luxe", "luxe", raw, "Steal a Luxe")
	moment(s, string.format("banked a %d-piece haul: +%s Gilt", #bag, Fortune.format(paid)))
	stamp(s, "luxeBank")
	return 0
end

GAMES.basement = function(s: Guest): number
	local p = s.p
	-- (A part of the course at a time: four stages, and the Treasury at the end.)
	for _ = 1, 4 do
		local n = s.stage + 1
		local stageT = (TIMES.stage + TIMES.stageSlow * (1 - p.skill)) * p.pace * (1 + n / 48)
		local falls = 0
		while falls < 3 and rng:n() < (0.12 + 0.45 * (1 - p.skill)) * (0.6 + n / 40) do
			falls += 1
			s.falls += 1
		end
		s.t += stageT + falls * TIMES.fall
		s.stage = n
		local paid = earn(s, "basement", "basement", Basement.stageRaw(n), "The Maison Basement")
		moment(s, string.format("Basement checkpoint %d: +%s Gilt%s", n, Fortune.format(paid), if falls > 0 then string.format(" (%d falls)", falls) else ""))
		local zone = BasementPlan.Zones[BasementPlan.zoneOf(n)]
		if zone.to == n then
			stamp(s, "basementPart")
		end
		if n >= BasementPlan.STAGES then
			local chest = Gilt.give(s.g, s.data, Fortune.scaled(800), "The Treasury")
			s.byGame.basement = (s.byGame.basement or 0) + chest
			moment(s, string.format("the Treasury's chest: +%s Gilt", Fortune.format(chest)))
			s.stage = 0
			break
		end
	end
	return 0
end

GAMES.gala = function(s: Guest): number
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
	end
	-- (The Ballroom's own day cap, as server/Attractions/Gala keeps it.)
	local cap = GalaRules.REWARDS.dailyGilt
	raw = math.max(0, math.min(raw, cap - s.galaRaw))
	s.galaRaw += raw
	s.t += TIMES.round * p.pace
	local paid = if raw > 0 then earn(s, "gala", "gala", raw, "Luxury Trivia") else 0
	moment(s, string.format("Luxury Trivia, %d right: +%s Gilt", correct, Fortune.format(paid)))
	stamp(s, "trivia")
	return 0
end

GAMES.race = function(s: Guest): number
	local p = s.p
	local score = p.skill + rng:n() * 0.6
	local place = 1
	for _ = 1, 3 do
		if rng:n() * 1.3 > score then
			place += 1
		end
	end
	s.t += (TIMES.raceWait + TIMES.race * (1.3 - 0.3 * p.skill)) * p.pace
	local c = Config.data.GrandPrix
	local raw = c.prizes[place] or c.finishGilt
	local paid = earn(s, "race", nil, raw, "Grand Prix")
	moment(s, string.format("Grand Prix, place %d: +%s Gilt", place, Fortune.format(paid)))
	stamp(s, "race")
	return 0
end

GAMES.executive = function(s: Guest): number
	-- (Build 115) The hourly heist: open to everyone, once an hour (joined in the five minutes
	-- before the top of it). Until it's on, the guest plays Steal a Luxe.
	local p = s.p
	if s.t < s.heistAt then
		return GAMES.luxe(s)
	end
	s.heistAt = s.t + 3600
	local t = (TIMES.executive + 300 * (1 - p.skill)) * p.pace
	for _, beat in { "the lift goes down", "the maze's seven clues", "the vault opens", "his treasury" } do
		s.t += t / 6
		moment(s, "Executive Suite: " .. beat)
	end
	s.t += t / 3
	-- What a heist pays, as the house pays it (shared/Executive's figures, each once): a share of
	-- the clues, the vault, his treasury by skill, the showdown, and the way out if they make it.
	local R = ExecPlan.Rewards
	local u = p.skill
	local base = R.vault + R.clue * math.clamp(math.floor(u * 2.2 + rng:n() * 0.8), 0, 3)
	if rng:n() < 0.4 + 0.5 * u then
		base += R.quiet
	end
	base += math.floor(ExecPlan.TREASURE_BASE * math.clamp(0.25 + 0.65 * u + (rng:n() - 0.5) * 0.2, 0.05, 1))
	local won = rng:n() < 0.45 + 0.5 * u
	if won then
		base += R.point * math.floor(1 + 3 * u) + R.complete + R.extract + ExecPlan.fastBonus(R.showdownFast, 240 + 200 * (1 - u), R.showFastFrom, R.showFastTo)
		if rng:n() < 0.3 + 0.5 * u then
			base += R.untagged
		end
		base = math.max(base, R.least)
	end
	base = math.min(base, R.cap)
	local paid = Gilt.give(s.g, s.data, Fortune.scaled(base), "The Executive Suite")
	s.byGame.executive = (s.byGame.executive or 0) + paid
	if won then
		moment(s, string.format("the heist done, out by the lift: +%s Gilt", Fortune.format(paid)))
		stamp(s, "executiveWin")
	else
		moment(s, string.format("he held the Suite this time; kept what was paid: +%s Gilt", Fortune.format(paid)))
	end
	return 0
end

local LIST = { "luxe", "basement", "gala", "race", "executive" }
local TOUR_GAME = { luxe = "luxe", basement = "basement", ballroom = "gala", grandprix = "race", executive = "executive" }

local function choose(s: Guest): string
	local p = s.p
	if p.plan == "fixed" then
		return (p.likes :: any)[rng:int(1, #(p.likes :: any))]
	elseif p.plan == "hot" then
		return HotSpot.at(simNow).id
	elseif p.plan == "tour" or p.plan == "follow" then
		-- (Follows the Grand Tour card: the next unstamped stop, the Hot Spot once it's full.)
		local stamps = GrandTour.card(s.data).stamps
		for _, stop in TourRules.Stops do
			local game = TOUR_GAME[stop.id]
			if not stamps[stop.id] and (game ~= "executive" or s.t >= s.heistAt) and not (p.plan == "follow" and game == "executive") then
				return game
			end
		end
		return HotSpot.at(simNow).id
	elseif p.plan == "boss" then
		return if s.t >= s.heistAt then "executive" else "luxe"
	elseif p.plan == "complete" then
		return if s.stage > 0 or not s.seen.basement then "basement" else LIST[rng:int(1, 4)]
	elseif p.plan == "switch" then
		if not s.current or s.t >= s.switchAt then
			s.switchAt = s.t + 180
			s.current = LIST[rng:int(1, 4)]
		end
		return s.current :: string
	end
	return LIST[rng:int(1, 4)]
end

local function shop(s: Guest)
	local p = s.p
	if p.shops == "never" then
		return
	end
	local want
	if p.shops == "cheap" then
		for _, item in SHELF do
			if not table.find(s.bought, item.name) and item.price <= s.data.gilt then
				want = item
			end
		end
	else
		-- (Saving for one fine piece: the dearest they could have by the end of an evening.)
		for _, item in SHELF do
			if not table.find(s.bought, item.name) and item.price <= s.data.gilt and item.price >= 50000 then
				want = item
			end
		end
	end
	if want then
		s.data.gilt -= want.price
		table.insert(s.bought, want.name)
		s.firstBuy = s.firstBuy or s.t
		moment(s, string.format("bought %s for %s Gilt", want.name, Fortune.format(want.price)))
		s.t += TIMES.shop
	end
end

---------------------------------------------------------------------------------------------------
-- The evening
---------------------------------------------------------------------------------------------------
local guests: { Guest } = {}
for i, p in PEOPLE do
	local g = H.guest(p.name, 11300 + i)
	local data = profiles[g].Data
	data.gilt = p.gilt
	local s: Guest = {
		p = p,
		g = g,
		data = data,
		t = p.joinAt or 0,
		ends = (p.joinAt or 0) + p.minutes * 60,
		moments = { p.joinAt or 0 },
		log = {},
		byGame = {},
		minutesIn = {},
		seen = {},
		stage = 0,
		galaRaw = 0,
		invites = p.invites or 0,
		heistAt = rng:int(0, 1800), -- (Build 115) when the next hourly heist is joinable for them
		bought = {},
		hotGilt = 0,
		tourGilt = 0,
		caught = 0,
		falls = 0,
		switchAt = 0,
		capped = false,
	}
	GrandTour.publish(g, data)
	table.insert(guests, s)
end

while true do
	local nextS
	for _, s in guests do
		if s.t < s.ends and (not nextS or s.t < nextS.t) then
			nextS = s
		end
	end
	if not nextS then
		break
	end
	local s = nextS
	simNow = START + s.t
	if s.p.plan == "afk" then
		s.t += 600
		moment(s, "still away from the keyboard")
	else
		local game = choose(s)
		if s.current ~= game or s.p.plan ~= "switch" then
			s.t += TIMES.travel * s.p.pace
		end
		s.seen[game] = true
		local before = s.t
		GAMES[game](s)
		s.minutesIn[game] = (s.minutesIn[game] or 0) + (s.t - before) / 60
		shop(s)
	end
end

-- The squad's jar, collected at the end of each evening (what each one earns an hour).
for _, s in guests do
	local rate = 0
	for _, id in s.p.rots or {} do
		rate += BrainrotList.rate(id, 1, nil)
	end
	if rate > 0 then
		local jar = Gilt.give(s.g, s.data, math.floor(rate * (s.ends - (s.p.joinAt or 0)) / 3600), "Brainrots")
		s.byGame.squad = jar
		s.t = s.ends
		moment(s, string.format("collected the squad's jar: +%s Gilt", Fortune.format(jar)))
	end
end

---------------------------------------------------------------------------------------------------
-- The report
---------------------------------------------------------------------------------------------------
local function longestGap(s: Guest): number
	table.sort(s.moments)
	local gap, last = 0, s.moments[1] or 0
	for _, m in s.moments do
		gap = math.max(gap, m - last)
		last = m
	end
	return math.max(gap, s.ends - last)
end
local lines = {}
local function out(fmt, ...)
	local line = string.format(fmt, ...)
	table.insert(lines, line)
	print(line)
end
out("PLAYTEST: 20 guests, one server, up to an hour each (Build %d)", module("ReplicatedStorage", "Shared", "Build").number)
out("%-5s %-46s %8s %9s %7s %6s %5s %9s %s", "who", "kind of player", "minutes", "earned", "per min", "games", "tour", "longest", "bought")
local totals = { earned = 0, gaps = {}, stamps = 0 }
-- (Past the day's soft cap, earned Gilt pays a quarter: who got there.)
local capAt = Config.data.Gilt.dailySoftCap * Config.data.Gilt.payoutScale
for _, s in guests do
	s.capped = (s.data.giltDay and s.data.giltDay.earned or 0) >= capAt
end
local findings = {}
for _, s in guests do
	local earned = 0
	for _, v in s.byGame do
		earned += v
	end
	earned += s.tourGilt
	local mins = (s.ends - (s.p.joinAt or 0)) / 60
	local games = 0
	for _ in s.seen do
		games += 1
	end
	local n = 0
	for _ in GrandTour.card(s.data).stamps do
		n += 1
	end
	local gap = longestGap(s) / 60
	out("%-5s %-46s %8d %9s %7s %6d %3d/5 %7.1f m  %s", s.p.name, string.sub(s.p.who, 1, 46), mins, Fortune.format(earned), Fortune.format(math.floor(earned / mins)), games, n, gap, if #s.bought > 0 then string.format("%d (first at %.0f m)", #s.bought, (s.firstBuy or 0) / 60) else "-")
	totals.earned += earned
	totals.stamps += n
	table.insert(totals.gaps, gap)
	s.summary = { earned = earned, perMin = earned / mins, gap = gap, games = games, stamps = n }
	if s.capped then
		table.insert(findings, string.format("%s reached the day's soft cap (earned Gilt past it pays a quarter)", s.p.name))
	end
	if s.p.plan ~= "afk" and gap > 8 then
		table.insert(findings, string.format("%s went %.1f minutes with nothing happening", s.p.name, gap))
	end
end
out("")
out("Gilt from each game, all guests together:")
local byGame = {}
for _, s in guests do
	for k, v in s.byGame do
		byGame[k] = (byGame[k] or 0) + v
	end
end
local mins = {}
for _, s in guests do
	for k, v in s.minutesIn do
		mins[k] = (mins[k] or 0) + v
	end
end
for _, k in { "basement", "luxe", "executive", "gala", "race", "squad" } do
	out("  %-10s %12s Gilt over %6.0f minutes  (%s a minute)", k, Fortune.format(byGame[k] or 0), mins[k] or 0, if (mins[k] or 0) > 0 then Fortune.format(math.floor((byGame[k] or 0) / mins[k])) else "-")
end
local hot, tour, caught, falls = 0, 0, 0, 0
for _, s in guests do
	hot += s.hotGilt
	tour += s.tourGilt
	caught += s.caught
	falls += s.falls
end
out("  Hot Spot bonus Gilt: %s; Grand Tour pay: %s; caught in Luxe %d times; Basement falls %d", Fortune.format(hot), Fortune.format(tour), caught, falls)
out("")
out("Findings:")
for _, f in findings do
	out("  - %s", f)
end
if #findings == 0 then
	out("  - none")
end
out("")
out("Each guest's evening (minute, what happened):")
for _, s in guests do
	out("[%s] %s", s.p.name, s.p.who)
	for i = 1, math.min(#s.log, 14) do
		out("   %s", s.log[i])
	end
	if #s.log > 14 then
		out("   ... %d more", #s.log - 14)
	end
end

-- What every evening must hold.
check("every guest's Gilt is whole, finite and never below zero", (function()
	for _, s in guests do
		local g = s.data.gilt
		if type(g) ~= "number" or g ~= g or g < 0 or g ~= math.floor(g) or g == math.huge then
			return false
		end
	end
	return true
end)())
check("every guest who plays earns something in their first five minutes", (function()
	for _, s in guests do
		if s.p.plan ~= "afk" then
			local first = math.huge
			for _, m in s.moments do
				if m > (s.p.joinAt or 0) then
					first = math.min(first, m)
				end
			end
			if first - (s.p.joinAt or 0) > 300 then
				return false
			end
		end
	end
	return true
end)())
check("no guest who's playing goes more than eight minutes with nothing happening", (function()
	for _, s in guests do
		if s.p.plan ~= "afk" and s.summary.gap > 8 then
			return false
		end
	end
	return true
end)())
-- (Build 116: a heist the Executive holds earns no stamp, by design; the guest who follows the card
-- still reaches all five games in the hour, and a lost heist is the only stamp that can be missing.)
check("the Grand Tour card takes the guest who follows it to all five games in an hour", (function()
	for _, s in guests do
		if s.p.name == "Tia" then
			if s.summary.stamps == 5 then
				return true
			end
			local tried = false
			for _, line in s.log do
				if string.find(line, "Executive Suite: the lift goes down", 1, true) then
					tried = true
				end
			end
			return s.summary.stamps == 4 and tried
		end
	end
	return false
end)())
check("everyone who plays a game today gets at least one Tour stamp", (function()
	for _, s in guests do
		if s.p.plan ~= "afk" and s.summary.stamps < 1 then
			return false
		end
	end
	return true
end)())
check("the Hot Spot paid a bonus to the guest who chases it", (function()
	for _, s in guests do
		if s.p.name == "Hal" then
			return s.hotGilt > 0
		end
	end
	return false
end)())
check("a new young player can afford something in the Boutique within their visit", (function()
	for _, s in guests do
		if s.p.name == "Nia" then
			return #s.bought > 0
		end
	end
	return false
end)())

pcall(function()
	require("@lune/fs").writeFile("tests/playtest20.out.txt", table.concat(lines, "\n") .. "\n")
end)
H.finish()
