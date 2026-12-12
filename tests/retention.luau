--!nocheck
-- (Build 137) Thirty days after the first visit: would the twenty guests of tests/playtest75.luau
-- come back, how often and for how long, what would they spend, and would this house become the
-- game they open first instead of the one they play now?
--
-- What's REAL (the house's own figures, read from its code): each guest's first visit (minutes,
-- attention, falls, Robux, their Gilt an hour, from tests/playtest75.day1.json); the Evening
-- Calendar's seven presents and the Christmas Calendar's twenty-five (and when it's up); the daily
-- streak (5% a day to 30%, its gifts at 3, 7, 14 and 30); the tip jar while away (20% for up to
-- 12 hours); the free spin a day (its prizes and odds); the play gifts (they start again each
-- day); Ascension's prices and multipliers; how much there is to find (Basement stages, brainrots,
-- curios, badges, Wardrobe pieces, Ascension levels); and every offer's Robux price.
--
-- What's MODELLED (estimates, all in M below, each varied in the sensitivity table): how often
-- someone plays Roblox at all, how strongly the game they already play pulls them, how fast an
-- unvisited game fades from mind, what a daily reason to come back is worth, how much new things,
-- getting better and friends matter, how fast the new things get used up, and the chance an offer
-- turns into a purchase.
--
-- THE YARDSTICK (assumptions, not measurements): the model is first tuned on an ordinary game (an
-- ordinary first visit, nothing to come back for) so it keeps about 25% of its players the next
-- day, 9% a week on and 3% a month on, rules of thumb for a decent Roblox game. The twenty guests are then run on
-- this house's real figures with the same tuning, so what comes out is how this house compares
-- with an ordinary game, not a forecast. What the model is good for: comparing one build with
-- another, and seeing which levers matter. It is a model of people, not people: never a forecast
-- of players or of revenue. Once the game is live, the Creator Dashboard's real D1, D7 and D30
-- replace every guess here (and the yardstick first of all).
--
-- Usage (from the repo root):  rojo sourcemap default.project.json -o sourcemap.json
--                              lune run tests/playtest75.luau   (writes tests/playtest75.day1.json)
--                              lune run tests/retention.luau    (writes tests/retention.out.txt)

local H = require("./harness")
local check, module = H.check, H.module
local fs = require("@lune/fs")
local serde = require("@lune/serde")

local PEOPLE = require("./personas")
local Evenings = module("ReplicatedStorage", "Shared", "Evenings")
local Advent = module("ReplicatedStorage", "Shared", "Advent")
local PlayGifts = module("ReplicatedStorage", "Shared", "PlayGifts")
local Wheel = module("ReplicatedStorage", "Shared", "Wheel")
local Brainrots = module("ReplicatedStorage", "Shared", "Brainrots")
local Curios = module("ReplicatedStorage", "Shared", "Curios")
local BadgeBook = module("ReplicatedStorage", "Shared", "BadgeBook")
local Basement = module("ReplicatedStorage", "Shared", "Basement")
local Ascension = module("ReplicatedStorage", "Shared", "Ascension")
local Wardrobe = module("ReplicatedStorage", "Shared", "Wardrobe")
local ProductConfig = module("ReplicatedStorage", "Shared", "ProductConfig")
local Build = module("ReplicatedStorage", "Shared", "Build")
local Streak = module("ServerScriptService", "Server", "Streak")

local okRead, raw = pcall(fs.readFile, "tests/playtest75.day1.json")
if not okRead then
	print("No first visits yet: run  lune run tests/playtest75.luau  first (it writes tests/playtest75.day1.json).")
	check("the first visits are there (run tests/playtest75.luau first)", false)
	H.finish()
	return
end
local DAY1 = {}
for _, r in serde.decode("json", raw) do
	DAY1[r.name] = r
end

---------------------------------------------------------------------------------------------------
-- M: the modelled figures (estimates). The sensitivity table moves each one by a quarter.
---------------------------------------------------------------------------------------------------
-- THE YARDSTICK: what an ordinary game keeps (rules of thumb). The model's three tuning figures
-- (K: how readily a pull becomes a visit; FADE: how much a repeated loop wears; HABIT: how much
-- longer a game stays in mind for each visit) are solved from these.
local YARD = { d1 = 0.25, d7 = 0.09, d30 = 0.03 }
local K, FADE, HABIT = 1, 0, 0
local M = {
	playKid = 0.85, -- the chance they play Roblox at all on a given day (12 and under; weekends +0.08)
	playTeen = 0.8,
	playAdult = 0.45,
	goTo = 0.62, -- how strongly the game they already play pulls, on average (by source below)
	memKid = 4, -- days: how fast an unvisited game fades from mind
	memTeen = 6,
	memAdult = 9,
	carry = 0.6, -- how much of yesterday's wish to come back carries over (the rest: the last visit)
	sharp = 2.2, -- how decisively the stronger pull wins the day
	calendar = 0.04, -- what each daily reason to come back is worth at its best (all together: ~0.17)
	streak = 0.03,
	jar = 0.025,
	wheel = 0.02,
	gifts = 0.02,
	goal = 0.03,
	novelty = 0.35, -- satisfaction from new things (times what's left unseen)
	mastery = 0.15, -- satisfaction from getting good at it
	frustration = 0.25, -- an early sting from falls and catches, fading as they learn
	social = 0.10, -- a friend in the house
	taste = 0.25, -- how much one roll of a guest differs from the next (some love it, some don't): up to this either way
	eat = 0.8, -- minutes of new things used up per minute played (times their appetite for them)
	growth = 0.35, -- how much their Gilt an hour grows per hour played (brainrots, places, upgrades)
	buy = 0.15, -- the base chance that an offer shown becomes a purchase
}
-- How strongly each source's usual game pulls, as a multiple of M.goTo (a TikTok-ad kid already
-- has a favourite; a friend's invite comes with the friend).
local GOTO_BY = { tiktok = 1.13, reddit = 0.97, youtube = 1.0, search = 0.9, friend = 0.88, returning = 0.8 }

---------------------------------------------------------------------------------------------------
-- The house's own figures
---------------------------------------------------------------------------------------------------
-- The free spin's average prize, in minutes of the guest's own Gilt (the wheel's odds).
local WHEEL_MIN = 0
for _, prize in Wheel.Prizes do
	if prize.kind == "gilt" then
		WHEEL_MIN += prize.weight / Wheel.total() * prize.minutes
	end
end
-- What the play gifts give in a day (minutes of Gilt), for a visit of `m` minutes.
local function giftMinutes(m: number): number
	local t = 0
	for _, g in PlayGifts.Ladder do
		if g.at <= m and g.kind == "gilt" then
			t += g.minutes
		end
	end
	return t
end
-- How much there is to find: the house's own counts, times the minutes each takes (modelled).
local DEPTH = {
	{ "Basement stages", Basement.STAGES, 4 },
	{ "brainrots", #Brainrots.all(), 5 },
	{ "curios", #Curios.List, 1.5 },
	{ "badges", #BadgeBook.List, 2 },
	{ "Ascension levels", Ascension.MAX, 25 },
	{ "Wardrobe pieces", #Wardrobe.all, 0.5 },
	{ "first plays of the six games", 6, 25 },
	{ "Luxury Island", 1, 45 },
}
local DEPTH_MIN = 0
for _, d in DEPTH do
	DEPTH_MIN += d[2] * d[3]
end
local SQUAD_SHARE = 0.4 -- (modelled) the share of a guest's Gilt an hour that is their squad's

local function price(key: string): number
	local e = ProductConfig.byKey[key]
	return if e and e.Pricing then e.Pricing.ReferencePrice else 0
end
-- The offers a guest might be shown (one-time ones can't be bought twice), and who they suit.
local CATALOG = {
	{ key = "introduction", appeal = 0.6, once = true, fit = function(_p, d) return if d <= 7 then 1 else 0 end },
	{ key = "wheelSpins5", appeal = 0.3, fit = function(p) return p.greed end },
	{ key = "brainrotFeast", appeal = 0.25, fit = function(p) return p.greed end },
	{ key = "playGiftsAll", appeal = 0.2, fit = function(p) return p.greed * 0.8 end },
	{ key = "butler", appeal = 0.25, once = true, fit = function(p) return if p.plan == "afk" then 1.5 else 0.6 end },
	{ key = "brainrotPenthouse", appeal = 0.3, once = true, fit = function(p) return if p.collects then 1.3 else 0.8 end },
	{ key = "doubleGilt", appeal = 0.15, once = true, fit = function(p) return p.greed end },
	{ key = "goldKey", appeal = 0.07, once = true, fit = function(p) return if p.shopper then 1.3 else 0.7 end },
	{ key = "velocityElite", appeal = 0.12, once = true, fit = function(p) return 1 - p.skill * 0.5 end },
	{ key = "ledger", appeal = 0.2, once = true, fit = function(_p, _d, st) return if st.sessions >= 5 then 1 else 0.2 end },
	{ key = "grandPrixGarage", appeal = 0.2, once = true, fit = function(p) return (p.likes and p.likes.race or 0.4) * 1.5 end },
	{ key = "basementSkip", appeal = 0.3, fit = function(p) return (1 - p.skill) * (p.likes and p.likes.basement or 0.4) * 1.5 end },
	{ key = "jetAurora", appeal = 0.15, once = true, fit = function(p) return if p.shopper then 1.4 else 0.5 end },
}
for _, c in CATALOG do
	c.price = price(c.key)
end

---------------------------------------------------------------------------------------------------
-- The model
---------------------------------------------------------------------------------------------------
local seed = 1377
local function rand(): number
	seed = (seed * 16807) % 2147483647
	return seed / 2147483647
end
local function clamp(x: number, a: number, b: number): number
	return math.max(a, math.min(b, x))
end
local function group(p): string
	return if p.age <= 12 then "kid" elseif p.age <= 17 then "teen" else "adult"
end

local START = os.time({ year = 2026, month = 12, day = 12, hour = 15 }) -- today: the Christmas Calendar is up
local DAYS = 30

-- Today's reasons to come back, each from 0 to its M figure: the house's own figures, weighed
-- against what this guest now earns.
local function hooksToday(st, p, d: number, now: number, S)
	local out = {}
	local hr = math.max(st.hourly, 1)
	if Advent.active(now) and not S.noAdvent and st.advent < Advent.DAYS then
		-- (The house's own figures: since Build 138 at least so many hours of the guest's own Gilt;
		-- S.oldCalendar: the fixed figure, as before.)
		local g = Advent.Gifts[st.advent + 1]
		local gilt = if S.oldCalendar then Advent.giltOf(g) else Advent.giltFor(g, hr)
		local v = if g.item then 1 else clamp(0.3 + 0.7 * (gilt / hr) / 0.5, 0.3, 1)
		out.calendar = M.calendar * v
		st.calValue = gilt / hr
	else
		local pres = Evenings.present(st.calStep + 1, st.calWeeks, if S.oldCalendar then nil else hr)
		local v = if pres.curio and st.calWeeks == 0 then 1 else clamp(0.3 + 0.7 * (pres.gilt / hr) / 0.5, 0.3, 1)
		out.calendar = M.calendar * v
		st.calValue = pres.gilt / hr
	end
	if st.last == d - 1 and st.streak >= 2 then
		local gift = if Streak.gift(st.streak + 1) > 0 then 1 else 0
		local boost = (Streak.boostFor(st.streak) - 1) / Streak.MOST
		out.streak = M.streak * clamp(boost * 0.7 + gift * 0.3, 0, 1)
	end
	local away = math.min((d - st.last) * 24 - 1, Brainrots.OFFLINE_HOURS)
	local jarHours = Brainrots.OFFLINE_SHARE * away * SQUAD_SHARE
	out.jar = M.jar * clamp(jarHours, 0, 1) * clamp(p.greed, 0, 1.2)
	out.wheel = M.wheel * clamp(WHEEL_MIN / 30, 0, 1)
	out.gifts = M.gifts * clamp(giftMinutes(45) / 60, 0, 1)
	if st.asc < Ascension.MAX then
		local cost = Ascension.price(st.asc + 1) or math.huge
		local hours = math.max(0, cost - st.bank) / hr
		out.goal = M.goal * clamp(1.5 / math.max(hours, 0.25), 0, 1)
	end
	if S.weekly and d % 7 == 0 then
		out.update = 0.06 -- a new thing announced (the scenario of a weekly update)
	end
	return out
end

-- One guest's thirty days (one roll of the dice).
local function trial(p, S)
	local d1 = DAY1[p.name]
	local g = group(p)
	local intended = p.minutes or 75
	local taste = M.taste * (rand() * 2 - 1)
	local sat0 = clamp(0.2 + 0.5 * (d1.minutes / intended) + 0.3 * (d1.att / 60) + 0.5 * taste, 0.05, 0.95)
	local goTo = clamp(M.goTo * (GOTO_BY[p.source] or 1) * (if g == "adult" then 0.75 else 1) * (if S.friend then 0.85 else 1), 0.05, 1.5)
	local playDay = if g == "kid" then M.playKid elseif g == "teen" then M.playTeen else M.playAdult
	local memory = if g == "kid" then M.memKid elseif g == "teen" then M.memTeen else M.memAdult
	local tau = 1 + 4 * (1 - p.skill) * p.pace
	local st = {
		pull = sat0,
		last = 0,
		streak = 1,
		sessions = 1,
		minutes = d1.minutes,
		spent = d1.spent,
		budget = p.budget - d1.spent,
		owned = {},
		hourly = math.max(d1.hourly, 20000),
		bank = d1.earned * 0.5,
		asc = d1.asc or 0,
		consumed = d1.minutes * M.eat * p.novelty,
		calStep = 1,
		calWeeks = 0,
		advent = if Advent.active(START) and not S.noAdvent then 1 else 0,
		calValue = 0,
		active = { [0] = true },
		robloxDays = 0,
		firstDays = 0,
		lateDays = 0,
		lateFirst = 0,
		why = nil,
		calSeen = {},
	}
	for _, b in d1.bought do
		for _, c in CATALOG do
			if string.find(b, "R%$" .. c.price .. "%)") and c.once then
				st.owned[c.key] = true
			end
		end
	end
	local start = if S.noAdvent then os.time({ year = 2027, month = 2, day = 6, hour = 15 }) else START
	for d = 1, DAYS do
		local now = start + d * 86400
		local day = math.floor(now / 86400)
		local wd = (day + 4) % 7
		local weekend = wd == 0 or wd == 6
		if rand() > playDay + (if weekend and g ~= "adult" then 0.08 else 0) then
			st.pull *= 0.985
			continue
		end
		st.robloxDays += 1
		local remember = math.exp(-(d - st.last - 1) / (memory * (1 + HABIT * (st.sessions - 1))))
		local hooks = hooksToday(st, p, d, now, S)
		local miss = 1
		for k, v in hooks do
			if not (S.off and S.off[k]) then
				miss *= 1 - v
			end
		end
		local h = 1 - miss
		local ours = st.pull + h
		local first = ours > goTo
		if first then
			st.firstDays += 1
		end
		if d >= 24 then
			st.lateDays += 1
			if first then
				st.lateFirst += 1
			end
		end
		local share = ours ^ M.sharp / (ours ^ M.sharp + goTo ^ M.sharp)
		local novelty = clamp(1 - st.consumed / (DEPTH_MIN * (if S.weekly then 1 + 0.12 * math.floor(d / 7) else 1)), 0, 1) ^ 0.6
		local pVisit = remember * clamp(K * share, 0, 1)
		if rand() < pVisit then
			st.active[d] = true
			st.sessions += 1
			st.streak = if st.last == d - 1 then st.streak + 1 else 1
			st.last = d
			if st.advent > 0 and st.advent < Advent.DAYS and Advent.active(now) and not S.noAdvent then
				st.advent += 1
			else
				st.calStep += 1
				if st.calStep >= 7 then
					st.calStep = 0
					st.calWeeks += 1
				end
			end
			table.insert(st.calSeen, st.calValue)
			local mastery = 1 - math.exp(-st.sessions / tau)
			local keen = clamp(0.35 + 0.9 * st.pull + 0.25 * novelty, 0.2, 1.3) * (if first then 1 else 0.6)
			local usual = (if g == "kid" then 40 elseif g == "teen" then 45 else 30) * (if p.minutes then p.minutes / 45 else 1)
			local mins = usual * keen * (0.75 + 0.5 * rand())
			st.minutes += mins
			st.consumed += mins * M.eat * p.novelty
			local stings = clamp(((d1.falls or 0) + 2 * (d1.caught or 0)) / 10, 0, 1)
			local frust = M.frustration * (1 - mastery) * stings * (1 - p.skill)
			local social = if p.source == "friend" or S.friend then M.social else 0
			local sat = clamp(0.25 + M.novelty * novelty * p.novelty + M.mastery * mastery + social + 0.5 * h + taste - frust - FADE * math.min(math.sqrt(st.sessions - 1), 2), 0, 1)
			st.pull = M.carry * st.pull + (1 - M.carry) * sat
			-- Gilt: banked, and their earning grows (more slowly near the top of Ascension).
			st.bank += st.hourly * mins / 60
			st.hourly *= 1 + M.growth * mins / 60 * (1 - 0.5 * st.asc / Ascension.MAX)
			local cost = Ascension.price(st.asc + 1)
			if cost and st.bank >= cost then
				st.asc += 1
				st.bank = 0
				st.hourly *= Ascension.mult(st.asc) / Ascension.mult(st.asc - 1)
			end
			-- Two offers a visit at most (the house's own rule: once a session each), from those that suit.
			local shown = 0
			for _ = 1, 4 do
				if shown >= 2 then
					break
				end
				local c = CATALOG[1 + math.floor(rand() * #CATALOG)]
				local fit = c.fit(p, d, st)
				if fit > 0 and not st.owned[c.key] and c.price > 0 then
					shown += 1
					local attach = math.min(1, 0.4 + 0.08 * st.sessions)
					local pBuy = M.buy * p.spend * (0.4 + sat) * attach * c.appeal * fit
					if c.price <= st.budget and rand() < pBuy then
						st.budget -= c.price
						st.spent += c.price
						if c.once then
							st.owned[c.key] = true
						end
					end
				end
			end
		else
			st.pull *= 0.97
			-- Why: read at the first day they could have come and didn't (after that, it's habit lost).
			if st.missedSince ~= st.last then
				st.missedSince = st.last
				local stings = clamp(((d1.falls or 0) + 2 * (d1.caught or 0)) / 10, 0, 1) * (1 - p.skill)
				st.why = if novelty < 0.35 then "seenAll" elseif st.sessions <= 2 and stings > 0.35 then "hard" elseif st.sessions >= 4 then "worn" elseif st.pull < 0.5 then "noGrab" else "goTo"
			end
		end
	end
	return st
end

local TRIALS = 400
-- Run every guest TRIALS times under scenario S; their averages.
local function run(S, people, trials)
	local res = { byName = {}, curve = {}, all = { d1 = 0, d7 = 0, d30 = 0, week4 = 0, sessions = 0, minutes = 0, spent = 0, payers = 0, first = 0, replaced = 0, n = 0 }, why = {}, cal = {} }
	for d = 0, DAYS do
		res.curve[d] = 0
	end
	for pi, p in people or PEOPLE do
		local r = { d1 = 0, d7 = 0, d30 = 0, week4 = 0, sessions = 0, minutes = 0, spent = 0, payers = 0, first = 0, replaced = 0, n = 0 }
		for t = 1, trials or TRIALS do
			-- Each roll its own dice (the same for every scenario), so scenarios differ only by what they change.
			seed = (1377 + pi * 7919 + t * 104729) % 2147483646 + 1
			local st = trial(p, S)
			r.n += 1
			r.d1 += if st.active[1] then 1 else 0
			r.d7 += if st.active[7] then 1 else 0
			r.d30 += if st.active[30] then 1 else 0
			local w4 = false
			for d = 24, DAYS do
				if st.active[d] then
					w4 = true
				end
			end
			r.week4 += if w4 then 1 else 0
			r.sessions += st.sessions
			r.minutes += st.minutes
			r.spent += st.spent
			r.payers += if st.spent > 0 then 1 else 0
			r.first += if st.robloxDays > 0 then st.firstDays / st.robloxDays else 0
			r.replaced += if st.lateDays > 0 and st.lateFirst / st.lateDays >= 0.5 then 1 else 0
			for d = 0, DAYS do
				res.curve[d] += if st.active[d] then 1 else 0
			end
			if not w4 and st.why then
				res.why[st.why] = (res.why[st.why] or 0) + 1
			end
			for i, v in st.calSeen do
				local e = res.cal[i] or { sum = 0, n = 0 }
				e.sum += v
				e.n += 1
				res.cal[i] = e
			end
		end
		res.byName[p.name] = r
		for k, v in r do
			res.all[k] += v
		end
	end
	local n = res.all.n
	for d = 0, DAYS do
		res.curve[d] /= n
	end
	return res
end
local function rate(r, k: string): number
	return r[k] / r.n
end

-- The yardstick: an ordinary game, an ordinary first visit (half an hour of a planned 75, middling
-- attention), and none of this house's daily reasons to come back.
local REF = { name = "(ordinary)", age = 11, who = "an ordinary game's ordinary player", source = "youtube", device = "desktop", skill = 0.5, pace = 1.1, boredom = 1, greed = 0.9, novelty = 1, spend = 0.3, budget = 400, plan = "fun" }
DAY1[REF.name] = { name = REF.name, minutes = 30, att = 30, spent = 0, bought = {}, falls = 2, caught = 0, hourly = 300000, earned = 500000, asc = 0 }
local NO_HOOKS = { off = { calendar = true, streak = true, jar = true, wheel = true, gifts = true, goal = true } }
local function yard(): any
	return run(NO_HOOKS, { REF }, 1500).all
end
-- Solve the three by halving: K for the yardstick's D1 (nothing else touches a first return), then
-- for each HABIT the FADE that gives its D7, keeping the HABIT whose D30 is the yardstick's.
local function tune()
	FADE, HABIT = 0, 0
	local lo, hi = 0.05, 4
	for _ = 1, 22 do
		K = (lo + hi) / 2
		if rate(yard(), "d1") < YARD.d1 then
			lo = K
		else
			hi = K
		end
	end
	local function solveFade()
		local a, b = 0, 0.8
		for _ = 1, 14 do
			FADE = (a + b) / 2
			if rate(yard(), "d7") > YARD.d7 then
				a = FADE
			else
				b = FADE
			end
		end
	end
	local hl, hh = 0, 3
	for _ = 1, 12 do
		HABIT = (hl + hh) / 2
		solveFade()
		if rate(yard(), "d30") < YARD.d30 then
			hl = HABIT
		else
			hh = HABIT
		end
	end
	solveFade()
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
local function pct(x: number): string
	return string.format("%3.0f%%", x * 100)
end

tune()
local Y = yard()
local base = run({})
out("RETENTION 30: the twenty guests of playtest75, thirty days after their first visit (Build %d). A MODEL of people on the house's real daily systems; %d rolls each.", Build.number, TRIALS)
out("Starting %s (the Christmas Calendar is up). Tuned on THE YARDSTICK, an ordinary game: D1 %s, D7 %s, D30 %s (K %.3f, fade %.3f, habit %.3f). Compare, don't forecast.", os.date("!%d %b %Y", START), pct(rate(Y, "d1")), pct(rate(Y, "d7")), pct(rate(Y, "d30")), K, FADE, HABIT)
out("")
out("%-4s %-3s %-38s %5s %5s %5s %6s %8s %7s %7s %6s %6s", "who", "age", "kind of player", "D1", "D7", "D30", "week4", "sessions", "minutes", "R$ 30d", "payer", "1st")
for _, p in PEOPLE do
	local r = base.byName[p.name]
	out("%-4s %-3d %-38s %5s %5s %5s %6s %8.1f %7.0f %7.0f %6s %6s", p.name, p.age, string.sub(p.who, 1, 38), pct(rate(r, "d1")), pct(rate(r, "d7")), pct(rate(r, "d30")), pct(rate(r, "week4")), r.sessions / r.n, r.minutes / r.n, r.spent / r.n, pct(rate(r, "payers")), pct(r.first / r.n))
end
local A = base.all
out("%-46s %5s %5s %5s %6s %8.1f %7.0f %7.0f %6s %6s", "ALL (each guest weighed alike)", pct(rate(A, "d1")), pct(rate(A, "d7")), pct(rate(A, "d30")), pct(rate(A, "week4")), A.sessions / A.n, A.minutes / A.n, A.spent / A.n, pct(rate(A, "payers")), pct(A.first / A.n))
out("  D1/D7/D30: came back on that day after the first. week4: came at least once in days 24 to 30. R$: Robux in 30 days, the first visit included.")
out("  1st: the share of their Roblox days on which this house pulled harder than the game they already play.")
out("  Would it replace their go-to game? In week four it was their first choice on most of their Roblox days in %s of the rolls.", pct(rate(A, "replaced")))
out("")
out("Who's still here, day by day (all guests):")
local row = {}
for d = 0, DAYS do
	table.insert(row, string.format("%d:%s", d, string.gsub(pct(base.curve[d]), " ", "")))
end
out("  %s", table.concat(row, "  ", 1, 16))
out("  %s", table.concat(row, "  ", 17, #row))
out("")
out("Why the ones who stopped coming stopped (read on the first day they could have come and didn't):")
local whyN = 0
for _, v in base.why do
	whyN += v
end
local WHY = {
	goTo = "their usual game won the day, and the habit never formed",
	noGrab = "the last visit didn't grab them enough",
	worn = "a few visits in, the loop wore thin",
	hard = "it was hard at first (falls, catches) and they didn't return",
	seenAll = "seen it all: little new left",
}
for _, k in { "goTo", "noGrab", "worn", "hard", "seenAll" } do
	if base.why[k] then
		out("  %s  %s", pct(base.why[k] / whyN), WHY[k])
	end
end
out("")
out("The daily calendar's present, in hours of the guest's own Gilt (the real presents; their earning modelled):")
local function calRow(res): string
	local cr = {}
	for i = 1, 12 do
		local e = res.cal[i]
		if e and e.n > 0 then
			table.insert(cr, string.format("%d: %.2f h", i + 1, e.sum / e.n))
		end
	end
	return table.concat(cr, "  ")
end
out("  Christmas Calendar, by visit:   %s", calRow(base))
local feb = run({ noAdvent = true })
out("  Evening Calendar, by visit:     %s", calRow(feb))
out("  Evenings before Build 138:      %s", calRow(run({ noAdvent = true, oldCalendar = true })))
out("  (The free spin's average prize is %.0f minutes of their Gilt and the play gifts reach %.0f minutes in a 45-minute visit: both grow with them. The streak's gifts too.)", WHEEL_MIN, giftMinutes(45))
out("")
out("What each daily system is worth (the whole model again without it):")
for _, k in { "calendar", "streak", "jar", "wheel", "gifts", "goal" } do
	local r = run({ off = { [k] = true } }).all
	out("  without the %-8s D1 %s  D7 %s  D30 %s   (%+.1f, %+.1f, %+.1f points)", k, pct(rate(r, "d1")), pct(rate(r, "d7")), pct(rate(r, "d30")), (rate(r, "d1") - rate(A, "d1")) * 100, (rate(r, "d7") - rate(A, "d7")) * 100, (rate(r, "d30") - rate(A, "d30")) * 100)
end
out("")
out("Scenarios:")
local SCEN = {
	{ "as it is (Christmas launch)", {} },
	{ "launched in February (no Christmas Calendar)", { noAdvent = true } },
	{ "before Build 138 (each calendar present a fixed figure)", { oldCalendar = true } },
	{ "a little new every week (an update announced each 7 days)", { weekly = true } },
	{ "everyone came with a friend", { friend = true } },
	{ "weekly updates and friends together", { weekly = true, friend = true } },
}
local scen = {}
for _, s in SCEN do
	local r = run(s[2]).all
	scen[s[1]] = r
	out("  %-62s D1 %s  D7 %s  D30 %s  week4 %s  R$ %4.0f  1st %s", s[1], pct(rate(r, "d1")), pct(rate(r, "d7")), pct(rate(r, "d30")), pct(rate(r, "week4")), r.spent / r.n, pct(r.first / r.n))
end
out("")
out("Sensitivity: each modelled figure a quarter lower and a quarter higher (D7 and D30 move by, in points):")
local sens = {}
for k, v in M do
	local lo, hi
	M[k] = v * 0.75
	lo = run({}).all
	M[k] = v * 1.25
	hi = run({}).all
	M[k] = v
	table.insert(sens, { k = k, d7 = (rate(hi, "d7") - rate(lo, "d7")) * 100, d30 = (rate(hi, "d30") - rate(lo, "d30")) * 100 })
end
table.sort(sens, function(a, b)
	return math.abs(a.d7) + math.abs(a.d30) > math.abs(b.d7) + math.abs(b.d30)
end)
for i, s in sens do
	if i > 12 then
		break
	end
	out("  %-12s D7 %+5.1f   D30 %+5.1f", s.k, s.d7, s.d30)
end
out("  (The top of this list is what the real game's numbers should be checked against first.)")
out("And the yardstick itself (the model retuned each time):")
for _, y in { { "d1", 0.20 }, { "d1", 0.30 }, { "d7", 0.07 }, { "d7", 0.11 }, { "d30", 0.02 }, { "d30", 0.045 } } do
	local was = YARD[y[1]]
	YARD[y[1]] = y[2]
	tune()
	local r = run({}).all
	YARD[y[1]] = was
	out("  an ordinary game's %s at %s:  this house D1 %s  D7 %s  D30 %s  1st %s", string.upper(y[1]), pct(y[2]), pct(rate(r, "d1")), pct(rate(r, "d7")), pct(rate(r, "d30")), pct(r.first / r.n))
end
tune()

check("every rate is a share between 0 and 1", (function()
	for _, r in base.byName do
		for _, k in { "d1", "d7", "d30", "week4", "payers", "replaced" } do
			local x = rate(r, k)
			if x ~= x or x < 0 or x > 1 then
				return false
			end
		end
	end
	return true
end)())
check("no guest ever spends more Robux than they have", (function()
	seed = 99
	for _, p in PEOPLE do
		for _ = 1, 50 do
			if trial(p, {}).spent > p.budget then
				return false
			end
		end
	end
	return true
end)())
check("the same rolls give the same answer", rate(run({}).all, "d7") == rate(A, "d7"))
check("every one of the twenty has a first visit to start from", (function()
	for _, p in PEOPLE do
		if not DAY1[p.name] then
			return false
		end
	end
	return true
end)())

pcall(function()
	fs.writeFile("tests/retention.out.txt", table.concat(lines, "\n") .. "\n")
end)
H.finish()
