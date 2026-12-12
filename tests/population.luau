--!nocheck
-- (Build 142) A population of simulated players, thirty days after their first visit, on six kinds
-- of player and four kinds of device, tuned to what Roblox games are published to keep.
--
-- Every figure here carries one of these labels (the report uses the same ones):
--   PUBLISHED   GameAnalytics' Roblox benchmarks, via GameDevReports (data to mid-2026; established
--               titles only): the median game keeps 10.3% on day 1, 1.6% on day 7, 0.5% on day 30;
--               the top 1% keep 22.2%, 9.1%, 4.7%. Roblox's 2024 annual report: 80% of players on
--               mobile, 17% on PC, 3% on console.
--   REAL        read from this house's code: the Living House's content (weeks, rules, hunt pieces),
--               the store's held-back products and its prices.
--   ASSUMPTION  everything else: the six kinds of player and their shares, what each cares about,
--               the phone/tablet split of mobile, how often someone plays Roblox, how far a device
--               gets in the way, and the scorecard below (how this house compares, lever by lever,
--               with the best games on Roblox: a judgement, with the evidence written beside it).
--   SIMULATION  what comes out. A model of people, never people: it compares one build with
--               another and shows which levers matter. It is not a forecast of players or revenue.
--
-- How it's tuned (two anchors, nothing invented): a game scoring the median on every lever is
-- tuned to keep exactly the PUBLISHED median (10.3 / 1.6 / 0.5); a game near the best on every
-- lever (0.9) is tuned to the PUBLISHED top 1% on day 7 (9.1%), and its day 1 and day 30 are then
-- a check on the model (they aren't tuned). This house's scorecard places it between the two.
--
-- Usage (from the repo root):  rojo sourcemap default.project.json -o sourcemap.json
--                              lune run tests/population.luau   (writes tests/population.out.txt)

local H = require("./harness")
local check, module = H.check, H.module
local fs = require("@lune/fs")

local LivingHouse = module("ReplicatedStorage", "Shared", "LivingHouse")
local WeeklyContent = module("ReplicatedStorage", "Shared", "WeeklyContent")
local ProductConfig = module("ReplicatedStorage", "Shared", "ProductConfig")
local Config = H.Config

local process = require("@lune/process")
local DAYS = 30
local N_MAIN = 40000 -- players in each reported run
local N_CAL = 20000 -- players in each tuning run

---------------------------------------------------------------------------------------------------
-- PUBLISHED anchors
---------------------------------------------------------------------------------------------------
local MEDIAN = { d1 = 0.103, d7 = 0.016, d30 = 0.005 }
local TOP1 = { d1 = 0.222, d7 = 0.091, d30 = 0.047 }
local OLD_YARD = { d1 = 0.25, d7 = 0.09, d30 = 0.03 } -- the yardstick tests/retention.luau used (Build 139)

---------------------------------------------------------------------------------------------------
-- ASSUMPTION: the players
---------------------------------------------------------------------------------------------------
-- The levers a game pulls (each scored 0 to 1; 0.25 = the median game, 0.9 = the best games):
--   first    the first visit: a clear goal, a reward fast, nothing confusing (fades after day 3)
--   daily    reasons to come back today (calendar, streak, jar, free spin, gifts, commissions)
--   variety  what's different today and this week (rotating rules, hunts, events)
--   depth    long goals (collections, stages, rebirths)
--   social   friends: playing together, shared goals, comparing
--   compete  boards, races, duels
--   fair     no pay-to-win, nobody paying to make you lose, nothing sold at the moment you fail
local LEVERS = { "first", "daily", "variety", "depth", "social", "compete", "fair" }

-- Six kinds of player (shares and weights: ASSUMPTION). Each kind's weights add up to 7, so the
-- median game (0.25 on every lever) fits every kind the same.
local KINDS = {
	{ id = "casual", share = 0.38, appetite = 0.8, spend = 0.6, friend = 1.0, w = { first = 1.6, daily = 1.3, variety = 1.0, depth = 0.5, social = 0.9, compete = 0.4, fair = 1.3 } },
	{ id = "progression", share = 0.18, appetite = 1.0, spend = 1.3, friend = 0.8, w = { first = 0.8, daily = 1.2, variety = 0.6, depth = 1.8, social = 0.5, compete = 0.9, fair = 1.2 } },
	{ id = "collector", share = 0.15, appetite = 1.1, spend = 1.4, friend = 0.8, w = { first = 0.8, daily = 1.1, variety = 1.4, depth = 1.6, social = 0.6, compete = 0.3, fair = 1.2 } },
	{ id = "social", share = 0.15, appetite = 0.8, spend = 0.9, friend = 2.5, w = { first = 0.9, daily = 0.8, variety = 1.0, depth = 0.5, social = 2.2, compete = 0.7, fair = 0.9 } },
	{ id = "explorer", share = 0.08, appetite = 1.5, spend = 0.7, friend = 0.8, w = { first = 1.0, daily = 0.6, variety = 2.0, depth = 1.4, social = 0.6, compete = 0.4, fair = 1.0 } },
	{ id = "competitive", share = 0.06, appetite = 1.0, spend = 1.2, friend = 1.0, w = { first = 0.7, daily = 0.7, variety = 0.7, depth = 1.0, social = 0.6, compete = 2.0, fair = 1.3 } },
}
-- Four devices (mobile 80 / PC 17 / console 3: PUBLISHED; phone 68 / tablet 12 of the mobile 80:
-- ASSUMPTION). friction: how far the device gets in the way (logit points; ASSUMPTION; console is
-- higher because no gamepad has been tried on this house). play: how long a visit lasts, relative.
local DEVICES = {
	{ id = "phone", share = 0.68, friction = 0.10, spend = 0.9 },
	{ id = "tablet", share = 0.12, friction = 0.05, spend = 1.0 },
	{ id = "PC", share = 0.17, friction = 0.0, spend = 1.1 },
	{ id = "console", share = 0.03, friction = 0.35, spend = 0.8 },
}
-- The rest of the people (ASSUMPTION; each varied in the sensitivity table, the model retuned).
local A = {
	habit = 0.8, -- how much each visit (up to 12) makes the next one likelier (logit, times sqrt)
	taste = 0.9, -- how much one player differs from the next (logit, standard deviation)
	robloxLow = 0.30, -- the chance they play Roblox at all on a day: from this...
	robloxHigh = 0.95, -- ...to this (spread evenly)
	friendShare = 0.12, -- new players who come with (or through) a friend
	friendPull = 0.6, -- what a friend in the game is worth (logit), times (0.5 + social)
	appetite = 0.25, -- how fast players use a game up, per visit (times each kind's own appetite)
	forget = 10, -- days after which an unvisited game is as forgotten as it gets (a lapsed player can still come back)
	firstDays = 3, -- days over which the first visit stops mattering
	topScore = 0.9, -- how a top-1% game scores on every lever
	payers = 0.02, -- a median game's share of new players who pay within 30 days
	spendSpread = 1.2, -- how unequal spending is (lognormal sigma)
}
-- (For trying the model: POP_<name>=value overrides one of these.)
for k, v in A do
	local o = process.env["POP_" .. k]
	if o and tonumber(o) then
		A[k] = tonumber(o)
	end
end
if process.env.POP_QUICK then
	N_MAIN, N_CAL = 10000, 10000
end

---------------------------------------------------------------------------------------------------
-- The scorecard (ASSUMPTION: a judgement, the evidence beside each move; REAL: what's in the code)
---------------------------------------------------------------------------------------------------
local function scores(t)
	local out = {}
	for _, l in LEVERS do
		out[l] = t[l] or 0.25
	end
	return out
end
local function with(base, changes)
	local out = table.clone(base)
	for k, v in changes do
		out[k] = v
	end
	return out
end
-- What the store held back (REAL): before Build 142 these were on sale; the store's breadth then
-- was this much wider, mostly cheap buys at a hard moment or against another guest.
local HELD = 0
for _ in ProductConfig.Held do
	HELD += 1
end
local STORE_BEFORE = 1 + HELD / #ProductConfig.List

-- Build 138, before the living house: a strong first ten minutes (Builds 123-125), the daily
-- calendar and streak and jar and spin and gifts and commissions, much to find (32 Basement stages,
-- the brainrots, curios, badges, Ascension), boards and six games; but every day the same as the
-- last, friends only side by side, and the store sold sabotage, shoves and steals between guests,
-- and a revive on a clock the moment a run failed.
local B138 = scores({ first = 0.6, daily = 0.75, variety = 0.35, depth = 0.75, social = 0.45, compete = 0.6, fair = 0.45 })
-- Build 139, the living house: a House Rule a day (7 a week), six pieces hidden each day in rooms
-- chosen by the date, a weekly theme (8 weeks before it repeats) with its spotlight brainrot, and a
-- six-stamp card with a prize never sold. Finds shared with a friend nearby.
local B139 = with(B138, { variety = 0.65, daily = 0.8, social = 0.5 })
-- Build 140: the House Fund (the whole server fills it together, everyone who helped is paid),
-- comparing cards with friends, inviting a friend to the hunt.
local B140 = with(B139, { social = 0.6 })
-- Build 141: the daily present shown is the present paid (to the Gilt), and it flies to the bar.
local B141 = with(B140, { daily = 0.85 })
-- Build 142: the lean store: nothing sold that takes from another guest or sells a way out of a
-- failure on a clock. (Gilt bought with Robux still counts on the Wealthiest boards: not 0.9.)
local B142 = with(B141, { fair = 0.7 })
-- Build 143, the House Regulars: regular weeks counted for good on a year-long ladder (seven rungs,
-- five never-sold pieces), rest days banked by regular weeks that keep the daily streak through a
-- day away, and the weekly season grown from 8 weeks to 13 (a regular's first season never repeats).
local B143 = with(B142, { daily = 0.9, variety = 0.75, depth = 0.85 })
-- Build 144, friends across servers: a free gift a day for each of five friends who play here, waiting
-- in their mailbox until they're in (any server), and the Circle's week filled together from any
-- server. Friends needn't share a server to play together any more. A JUDGEMENT of the lever (0.6 to
-- 0.7), not a measurement: Creator Hub's "Friend gift sent/opened" will say what it's worth.
local B144 = with(B143, { social = 0.7 })
local NOW, NOWNAME = B144, "Build 144"

local SCENARIOS = {
	{ id = "median", name = "a median Roblox game (tuned to the published median)", s = scores({}) },
	{ id = "top", name = "a top-1% game (tuned on day 7 only)", s = nil },
	{ id = "b138", name = "this house, Build 138 (before the living house)", s = B138, store = STORE_BEFORE },
	{ id = "b139", name = "+ the living house (rule, hunt, weekly card)", s = B139, store = STORE_BEFORE },
	{ id = "b140", name = "+ the House Fund, friends' cards, hunt invites", s = B140, store = STORE_BEFORE },
	{ id = "b141", name = "+ the daily present exact, and shown flying in", s = B141, store = STORE_BEFORE },
	{ id = "b142", name = "+ the lean store = Build 142", s = B142 },
	{ id = "b143", name = "+ the House Regulars, a 13-week season = Build 143", s = B143 },
	{ id = "b144", name = "+ friends across servers = Build 144 (now)", s = B144 },
	{ id = "livingOnly", name = "Build 138 + the living house only", s = with(B138, { variety = 0.65, daily = 0.8, social = 0.5 }), store = STORE_BEFORE },
	{ id = "socialOnly", name = "Build 138 + the social pieces only", s = with(B138, { social = 0.55 }), store = STORE_BEFORE },
	{ id = "storeOnly", name = "Build 138 + the lean store only", s = with(B138, { fair = 0.7 }) },
	{ id = "nextFirst", name = "NEXT: first visit tuned from the real funnel (first 0.8)", s = with(B144, { first = 0.8 }) },
	{ id = "nextWeekly", name = "NEXT: something new from the owner every week (variety 0.85)", s = with(B144, { variety = 0.85 }) },
	{ id = "nextFriends", name = "NEXT: a friends-first launch (30% come with a friend)", s = B144, friendShare = 0.30 },
	{ id = "nextConsole", name = "NEXT: checked with a gamepad on console", s = B144, console = 0.10 },
	{ id = "nextAll", name = "NEXT: all four together", s = with(B144, { first = 0.8, variety = 0.85 }), friendShare = 0.30, console = 0.10 },
}

---------------------------------------------------------------------------------------------------
-- The model
---------------------------------------------------------------------------------------------------
local function rng(seed: number)
	local s = seed
	return function(): number
		s = (s * 16807) % 2147483647
		return s / 2147483647
	end
end
local function normal(r): number
	return math.sqrt(-2 * math.log(r() + 1e-12)) * math.cos(2 * math.pi * r())
end
local function pick(list, r)
	local x, acc = r(), 0
	for _, e in list do
		acc += e.share
		if x <= acc then
			return e
		end
	end
	return list[#list]
end
local function logit(p: number): number
	return math.log(p / (1 - p))
end

-- The prices a purchase is drawn from (REAL reference prices of what's on sale; cheap ones likelier).
local function priceList(includeHeld: boolean)
	local out, total = {}, 0
	for _, e in ProductConfig.List do
		if e.ProductType == "DeveloperProduct" and (includeHeld or ProductConfig.Held[e.Key] == nil) then
			local p = e.Pricing.ReferencePrice
			local w = 1 / math.sqrt(p)
			total += w
			table.insert(out, { p = p, w = w })
		end
	end
	for _, e in out do
		e.w /= total
	end
	return out
end
local PRICES_BEFORE, PRICES_NOW = priceList(true), priceList(false)
local function drawPrice(list, r): number
	local x, acc = r(), 0
	for _, e in list do
		acc += e.w
		if x <= acc then
			return e.p
		end
	end
	return list[#list].p
end

-- One run: n players through thirty days. P: the tuned figures (K, DECAY, FADE, BETA, BUY).
local function simulate(sc, P, n: number, seed: number, detail: boolean?, longDays: number?)
	local r = rng(seed)
	-- (Build 143) A long run follows players for `longDays` (13 weeks) and counts their weeks:
	-- a REGULAR week is 4 or more days played in it; the measure is how many of those are followed
	-- by at least one day in the next week. Past day 30 the model is untuned: an extrapolation.
	local DAYS = longDays or DAYS
	local regWeeks, regBack, everRegular, regularWeeksHeld = 0, 0, 0, 0
	local backByWeek = table.create(13, 0)
	local regByWeek = table.create(13, 0)
	local s = sc.s
	local friendShare = sc.friendShare or A.friendShare
	local store = sc.store or 1
	local prices = if (sc.store or 1) > 1 then PRICES_BEFORE else PRICES_NOW
	local came = table.create(DAYS, 0)
	local sessions, payers, robux = 0, 0, 0
	local byKind, byDevice = {}, {}
	local why = { never = 0, drifted = 0 }
	for i = 1, n do
		local kind = pick(KINDS, r)
		local dev = pick(DEVICES, r)
		local friction = if dev.id == "console" and sc.console then sc.console else dev.friction
		local play = A.robloxLow + (A.robloxHigh - A.robloxLow) * r()
		local taste = A.taste * normal(r)
		local spend = kind.spend * dev.spend * math.exp(A.spendSpread * normal(r) - 0.5 * A.spendSpread * A.spendSpread)
		local friend = r() < friendShare * kind.friend
		local rest, wFirst = 0, kind.w.first
		for _, l in LEVERS do
			if l ~= "first" then
				rest += kind.w[l] * s[l]
			end
		end
		-- Wear: each visit uses the game up a little (less where it changes day to day and where there's
		-- far to go); it levels off (a game you know still pulls, a little less).
		local wearStep = A.appetite * kind.appetite * (1 - 0.75 * s.variety) * (1 - 0.5 * s.depth)
		local social = if friend then A.friendPull * (0.5 + s.social) else 0
		local wear, visits, last = 0, 1, 0
		local paid, mine = false, 0
		-- The first visit: a purchase there too.
		if r() < P.BUY * spend * store then
			paid = true
			mine += drawPrice(prices, r)
		end
		local d1, d7, d30 = false, false, false
		local wk = if longDays then table.create(longDays // 7 + 1, 0) else nil
		for d = 1, DAYS do
			if r() < play then
				local e = math.exp(-(d - 1) / A.firstDays)
				local fit = (rest + wFirst * (e * s.first + (1 - e) * 0.25)) / 7
				local z = P.K + P.BETA * (fit - 0.25) + taste + A.habit * math.sqrt(math.min(visits - 1, 12)) - P.FADE * (1 - math.exp(-wear)) - P.DECAY * math.min(d - last - 1, A.forget) - friction + social
				if r() < 1 / (1 + math.exp(-z)) then
					visits += 1
					last = d
					wear += wearStep
					came[d] += 1
					if wk then
						local k = (d - 1) // 7 + 1
						wk[k] += 1
					end
					if d == 1 then
						d1 = true
					elseif d == 7 then
						d7 = true
					elseif d == 30 then
						d30 = true
					end
					if r() < P.BUY * spend * store then
						paid = true
						mine += drawPrice(prices, r)
					end
				end
			end
		end
		if wk then
			local weeks = (longDays :: number) // 7
			local any = false
			for k = 1, weeks - 1 do
				if wk[k] >= 4 then
					any = true
					regWeeks += 1
					regularWeeksHeld += 1
					regByWeek[k] += 1
					if wk[k + 1] >= 1 then
						regBack += 1
						backByWeek[k] += 1
					end
				end
			end
			if wk[weeks] >= 4 then
				any = true
				regularWeeksHeld += 1
			end
			if any then
				everRegular += 1
			end
		end
		sessions += visits
		if paid then
			payers += 1
			robux += mine
		end
		if detail then
			local k = byKind[kind.id] or { n = 0, d1 = 0, d7 = 0, d30 = 0 }
			byKind[kind.id] = k
			local v = byDevice[dev.id] or { n = 0, d1 = 0, d7 = 0, d30 = 0 }
			byDevice[dev.id] = v
			for _, t in { k, v } do
				t.n += 1
				t.d1 += if d1 then 1 else 0
				t.d7 += if d7 then 1 else 0
				t.d30 += if d30 then 1 else 0
			end
			-- Why they stopped (gone at least a week before day 30): never back after the first
			-- visit; back a few times, then the loop wore thin (wear outweighs what they like); or
			-- back a few times, then other games won.
			if last < DAYS - 7 then
				if visits == 1 then
					why.never += 1
				else
					why.drifted += 1
				end
			end
		end
	end
	local out = { n = n, sessions = sessions / n, payers = payers / n, robux = robux / n * 1000, byKind = byKind, byDevice = byDevice, why = why, curve = {} }
	for d = 1, DAYS do
		out.curve[d] = came[d] / n
	end
	out.d1, out.d7, out.d14, out.d30 = out.curve[1], out.curve[7], out.curve[14], out.curve[30]
	if longDays then
		local function avg(a: number, b: number): number
			local s = 0
			for d = a, b do
				s += out.curve[d]
			end
			return s / (b - a + 1)
		end
		out.back = if regWeeks > 0 then regBack / regWeeks else 0
		out.everRegular = everRegular / n
		out.regularWeeks = if everRegular > 0 then regularWeeksHeld / everRegular else 0
		out.byWeek = {}
		for k = 1, (longDays // 7) - 1 do
			out.byWeek[k] = if regByWeek[k] > 0 then backByWeek[k] / regByWeek[k] else 0
		end
		-- The day-30 and day-90 figures smoothed over a week (one day is noisy at these sizes).
		out.w30, out.w90 = avg(27, 33), avg(longDays - 6, longDays)
	end
	return out
end

-- Tuning: K (the level), DECAY (how fast an unvisited game is forgotten) and FADE (how much a
-- repeated loop wears) so the median game keeps the PUBLISHED median on days 1, 7 and 30; then
-- BETA (how much the levers matter) so the top game keeps the PUBLISHED top 1% on day 7; then BUY
-- so the median game's payers are A.payers. Newton steps on a numerical Jacobian, in logits.
local function tune(target, seed: number)
	local P = { K = -1.8, DECAY = 0.3, FADE = 0.25, BETA = 6, BUY = 0.01 }
	local med = SCENARIOS[1]
	local function err(Q)
		local o = simulate(med, Q, N_CAL, seed)
		return { logit(math.max(o.d1, 1e-4)) - logit(target.d1), logit(math.max(o.d7, 1e-4)) - logit(target.d7), logit(math.max(o.d30, 1e-4)) - logit(target.d30) }, o
	end
	local names = { "K", "DECAY", "FADE" }
	local function norm(e)
		return e[1] * e[1] + e[2] * e[2] + 0.7 * e[3] * e[3]
	end
	local e0
	e0, o = err(P)
	for _ = 1, 14 do
		if math.abs(e0[1]) < 0.02 and math.abs(e0[2]) < 0.04 and math.abs(e0[3]) < 0.08 then
			break
		end
		local J = {}
		for j, nm in names do
			local Q = table.clone(P)
			local h = if nm == "K" then 0.1 else 0.05
			Q[nm] += h
			local e1 = err(Q)
			J[j] = { (e1[1] - e0[1]) / h, (e1[2] - e0[2]) / h, (e1[3] - e0[3]) / h }
		end
		-- Solve J x = -e0 (3x3, Cramer's rule; J[j] is column j).
		local function det(a, b, c)
			return a[1] * (b[2] * c[3] - b[3] * c[2]) - b[1] * (a[2] * c[3] - a[3] * c[2]) + c[1] * (a[2] * b[3] - a[3] * b[2])
		end
		local D = det(J[1], J[2], J[3])
		if math.abs(D) < 1e-9 then
			break
		end
		local rhs = { -e0[1], -e0[2], -e0[3] }
		local x = { det(rhs, J[2], J[3]) / D, det(J[1], rhs, J[3]) / D, det(J[1], J[2], rhs) / D }
		-- A damped step: halve it until the miss gets smaller (never a step that makes it worse).
		local took = false
		for _, f in { 1, 0.5, 0.25, 0.125 } do
			local Q = table.clone(P)
			for j, nm in names do
				Q[nm] += math.clamp(x[j] * f, -0.8, 0.8)
			end
			Q.DECAY = math.max(Q.DECAY, 0)
			Q.FADE = math.max(Q.FADE, 0)
			local e1, o1 = err(Q)
			if norm(e1) < norm(e0) then
				P, e0, o, took = Q, e1, o1, true
				break
			end
		end
		if not took then
			break
		end
	end
	P.miss = e0
	local medOut = o
	-- BETA: the top game's day 7 (secant).
	local top = { s = scores({ first = A.topScore, daily = A.topScore, variety = A.topScore, depth = A.topScore, social = A.topScore, compete = A.topScore, fair = A.topScore }) }
	local function topErr(b)
		local Q = table.clone(P)
		Q.BETA = b
		local t = simulate(top, Q, N_CAL, seed + 1)
		return logit(math.max(t.d7, 1e-4)) - logit(TOP1.d7), t
	end
	local b0, b1 = 3, 9
	local f0, f1 = topErr(b0), topErr(b1)
	local topOut
	for _ = 1, 8 do
		if math.abs(f1 - f0) < 1e-9 then
			break
		end
		local b2 = math.clamp(b1 - f1 * (b1 - b0) / (f1 - f0), 0, 40)
		b0, f0 = b1, f1
		b1 = b2
		f1, topOut = topErr(b1)
		if math.abs(f1) < 0.02 then
			break
		end
	end
	P.BETA = b1
	-- BUY: the median game's payers.
	local lo, hi = 0.0001, 0.05
	for _ = 1, 14 do
		local mid = math.sqrt(lo * hi)
		local Q = table.clone(P)
		Q.BUY = mid
		if simulate(med, Q, N_CAL, seed + 2).payers < A.payers then
			lo = mid
		else
			hi = mid
		end
	end
	P.BUY = math.sqrt(lo * hi)
	return P, medOut, topOut, top
end

---------------------------------------------------------------------------------------------------
-- Run it
---------------------------------------------------------------------------------------------------
local lines = {}
local function say(...)
	table.insert(lines, string.format(...))
end
local function near(x, t, rel)
	return math.abs(x - t) <= t * rel
end
local function pc(x: number): string
	return string.format("%5.1f%%", x * 100)
end

local P, medCal, topCal, topSc = tune(MEDIAN, 4242)
if process.env.POP_TUNEONLY then
	print(string.format("K %.2f DECAY %.3f FADE %.3f BETA %.2f | median %.3f %.4f %.4f | top %.3f %.4f %.4f", P.K, P.DECAY, P.FADE, P.BETA, medCal.d1, medCal.d7, medCal.d30, topCal and topCal.d1 or -1, topCal and topCal.d7 or -1, topCal and topCal.d30 or -1))
	return
end
SCENARIOS[2].s = topSc.s
local results = {}
for _, sc in SCENARIOS do
	results[sc.id] = simulate(sc, P, N_MAIN, 7001, true)
end
local med, now, before = results.median, results.b144, results.b138

say("POPULATION 30: %d simulated players per line, thirty days from their first visit (%s). A SIMULATION: a model of people, not people.", N_MAIN, NOWNAME)
say("Tuned on PUBLISHED benchmarks (GameAnalytics via GameDevReports, data to mid-2026, established titles): median game D1 10.3%% D7 1.6%% D30 0.5%%; top 1%% D1 22.2%% D7 9.1%% D30 4.7%%.")
say("Devices: mobile 80%% / PC 17%% / console 3%% (PUBLISHED, Roblox 2024 annual report); phone 68 / tablet 12 of the mobile (ASSUMPTION). Kinds of player and what they care about: ASSUMPTION.")
say("")
say("Tuning (K %.2f, forgetting %.3f a day, wear %.3f, lever weight %.2f, buy %.4f):", P.K, P.DECAY, P.FADE, P.BETA, P.BUY)
say("  median game   model D1 %s D7 %s D30 %s   published %s %s %s   (tuned)", pc(med.d1), pc(med.d7), pc(med.d30), pc(MEDIAN.d1), pc(MEDIAN.d7), pc(MEDIAN.d30))
local top = results.top
say("  top-1%% game   model D1 %s D7 %s D30 %s   published %s %s %s   (D7 tuned; D1 and D30 are the model's own: a check)", pc(top.d1), pc(top.d7), pc(top.d30), pc(TOP1.d1), pc(TOP1.d7), pc(TOP1.d30))
say("")
say("The scorecard (0.25 = the median game, %.1f = the best; a JUDGEMENT, the evidence is in tests/population.luau):", A.topScore)
local hdr = "  " .. string.format("%-12s", "")
for _, l in LEVERS do
	hdr ..= string.format("%8s", l)
end
say("%s", hdr)
for _, id in { "b138", "b139", "b140", "b141", "b142", "b143", "b144" } do
	local sc
	for _, x in SCENARIOS do
		if x.id == id then
			sc = x
		end
	end
	local row = "  " .. string.format("%-12s", "Build " .. string.sub(id, 2))
	for _, l in LEVERS do
		row ..= string.format("%8.2f", sc.s[l])
	end
	say("%s", row)
end
say("")
say("Scenarios                                                       D1     D7    D14    D30  visits  payers")
for _, sc in SCENARIOS do
	local o = results[sc.id]
	say("  %-60s %s %s %s %s  %5.2f  %s", sc.name, pc(o.d1), pc(o.d7), pc(o.d14), pc(o.d30), o.sessions, pc(o.payers))
end
say("  D1/D7/D14/D30: came back on that day. visits: in thirty-one days, the first included. payers: paid anything in 30 days")
say("  (the median game tuned to %d%% payers: an ASSUMPTION). Robux per player isn't shown: a few big spenders swing it more", math.floor(A.payers * 100 + 0.5))
say("  from run to run than any build does, so it can't rank builds. Average price of a purchase (REAL reference prices, cheap")
local function avgPrice(list)
	local t = 0
	for _, e in list do
		t += e.p * e.w
	end
	return t
end
say("  ones likelier): R$ %.0f with the held-back products on sale, R$ %.0f without.", avgPrice(PRICES_BEFORE), avgPrice(PRICES_NOW))
say("")
local function share(o, key, ref)
	return (o[key] / ref[key])
end
-- (Build 143) The yardstick the owner wants: a top-1% game. The median stays the model's anchor.
say("%s against a top-1%% game: D1 %d%%, D7 %d%%, D30 %d%% of what it keeps. Against Build 138: D7 %+.1f points, D30 %+.1f points.", NOWNAME, math.floor(share(now, "d1", top) * 100 + 0.5), math.floor(share(now, "d7", top) * 100 + 0.5), math.floor(share(now, "d30", top) * 100 + 0.5), (now.d7 - before.d7) * 100, (now.d30 - before.d30) * 100)
local where = (now.d7 - med.d7) / (top.d7 - med.d7)
say("On day 7 %s sits %d%% of the way from the median game to a top-1%% game (D1 x%.1f, D7 x%.1f, D30 x%.1f the median).", NOWNAME, math.floor(where * 100 + 0.5), share(now, "d1", med), share(now, "d7", med), share(now, "d30", med))
say("")
say("%-43s share     D1     D7    D30", NOWNAME .. " by kind of player")
for _, k in KINDS do
	local t = now.byKind[k.id]
	say("  %-40s %5.1f%% %s %s %s", k.id, t.n / now.n * 100, pc(t.d1 / t.n), pc(t.d7 / t.n), pc(t.d30 / t.n))
end
say("%-43s share     D1     D7    D30", NOWNAME .. " by device")
for _, dv in DEVICES do
	local t = now.byDevice[dv.id]
	say("  %-40s %5.1f%% %s %s %s%s", dv.id, t.n / now.n * 100, pc(t.d1 / t.n), pc(t.d7 / t.n), pc(t.d30 / t.n), if dv.id == "console" then "   (no gamepad tried on this house: friction assumed)" else "")
end
say("")
local gone, goneB = now.why.never + now.why.drifted, before.why.never + before.why.drifted
say("The ones who left (gone a week before day 30), %s (Build 138):", NOWNAME)
say("  %s (%s)  never came back after the first visit: the first visit and day 1 are where most are lost", pc(now.why.never / gone), pc(before.why.never / goneB))
say("  %s (%s)  came back, then stopped", pc(now.why.drifted / gone), pc(before.why.drifted / goneB))
say("")
say("Who comes back on each day (%% of new players): day, median game, top-1%% game, Build 138, %s", NOWNAME)
for d = 1, DAYS do
	say("  %2d  %5.2f  %5.2f  %5.2f  %5.2f", d, med.curve[d] * 100, top.curve[d] * 100, before.curve[d] * 100, now.curve[d] * 100)
end

-- (Build 143) Regulars: thirteen weeks. A regular week is 4 or more days played in it (Monday to
-- Sunday in the game; here, the week counted from the first visit). The measure the owner set: of
-- the regular weeks, how many are followed by at least one visit the next week. The game itself
-- now logs the real figure ("Regular week" and "Regular came back", Creator Hub custom events).
local LONG = 91
local long = {}
for _, id in { "median", "top", "b142", "b143", "b144", "nextAll" } do
	local sc = nil
	for _, x in SCENARIOS do
		if x.id == id then
			sc = x
		end
	end
	long[id] = simulate(sc, P, N_MAIN, 9101, false, LONG)
end
say("")
say("REGULARS (%s): thirteen weeks from the first visit. EXTRAPOLATED: the model is tuned to days 1, 7 and 30 only,", NOWNAME)
say("and nothing published says how regulars behave after that. Read it as builds compared, not as a forecast.")
say("                                           became a   regular weeks   regulars back   smoothed    smoothed")
say("                                           regular    per regular     the next week   day 30      day 90")
for _, id in { "top", "b144", "nextAll", "b143", "b142", "median" } do
	local x = long[id]
	local name = ({ top = "a top-1% game", b142 = "Build 142", b143 = "Build 143 (the House Regulars)", b144 = "Build 144 (friends across servers)", nextAll = "Build 144 + the four NEXT steps", median = "a median game" })[id]
	say("  %-40s %s      %5.1f          %s        %s     %s", name, pc(x.everRegular), x.regularWeeks, pc(x.back), pc(x.w30), pc(x.w90))
end
say("  became a regular: of new players, the share with at least one week of 4+ days in 13 weeks.")
local wkLine = "  regulars back the next week, by week (" .. NOWNAME .. "):"
for k = 1, #long.b144.byWeek do
	wkLine ..= string.format(" %d:%.0f%%", k, long.b144.byWeek[k] * 100)
end
say("%s", wkLine)
say("")

-- Sensitivity 1: the scorecard (no retuning): each of the current build's scores 0.1 lower and higher.
say("")
say("Sensitivity of %s to its own scorecard (each lever 0.1 lower / higher; points of D7 and D30):", NOWNAME)
local lever = {}
for _, l in LEVERS do
	local lo = simulate({ s = with(NOW, { [l] = math.max(0, NOW[l] - 0.1) }) }, P, N_MAIN, 7001)
	local hi = simulate({ s = with(NOW, { [l] = math.min(1, NOW[l] + 0.1) }) }, P, N_MAIN, 7001)
	table.insert(lever, { l = l, d7 = (hi.d7 - lo.d7) * 100, d30 = (hi.d30 - lo.d30) * 100, lo = lo, hi = hi })
end
table.sort(lever, function(a, b)
	return a.d7 > b.d7
end)
for _, x in lever do
	say("  %-8s  D7 %+5.2f   D30 %+5.2f   (D7 %s to %s)", x.l, x.d7, x.d30, pc(x.lo.d7), pc(x.hi.d7))
end

-- Sensitivity 2: each ASSUMPTION about people a quarter lower and higher, the model retuned to the
-- same published anchors each time (so only what the assumption changes about the house shows).
say("")
say("Sensitivity to the assumptions about people (each a quarter lower / higher, the model retuned each time):")
local ASSUME = { "habit", "taste", "friendPull", "appetite", "forget", "firstDays", "topScore" }
local sens = {}
for _, key in ASSUME do
	local base = A[key]
	local got = {}
	for _, f in { 0.75, 1.25 } do
		A[key] = if key == "topScore" then math.min(1, base * f) else base * f
		local Q, _, topO = tune(MEDIAN, 4242)
		local o = simulate({ s = NOW }, Q, N_CAL, 7001)
		local m = simulate(SCENARIOS[1], Q, N_CAL, 7001)
		local ok = near(m.d1, MEDIAN.d1, 0.15) and near(m.d7, MEDIAN.d7, 0.25) and near(m.d30, MEDIAN.d30, 0.5) and topO ~= nil and near(topO.d7, TOP1.d7, 0.2)
		table.insert(got, { d7 = o.d7, d30 = o.d30, m7 = m.d7, m30 = m.d30, ok = ok })
	end
	A[key] = base
	table.insert(sens, { key = key, lo = got[1], hi = got[2] })
end
local sensOk = 0
for _, x in sens do
	local function part(g)
		return if g.ok then string.format("D7 %s D30 %s", pc(g.d7), pc(g.d30)) else "(couldn't be retuned to the anchors)"
	end
	say("  %-10s  a quarter lower: %-24s  higher: %s", x.key, part(x.lo), part(x.hi))
	sensOk += (if x.lo.ok then 1 else 0) + (if x.hi.ok then 1 else 0)
end

-- The previous model (tests/retention.luau, Build 139) measured the house against an "ordinary game"
-- it assumed kept 25 / 9 / 3 (a rule of thumb). Its own figures, read from its output, beside these.
say("Against the previous model (tests/retention.luau, Build 138; its ordinary game assumed to keep D1 25%% D7 9%% D30 3%%):")
say("  previous: Build 138 kept D1 38%%, D7 20%%, D30 7%%: x1.5, x2.2, x3.5 its ordinary game (25 / 9 / 2 in its own runs)")
say("  now:      Build 138 keeps D1 %s, D7 %s, D30 %s: x%.1f, x%.1f its median game (tuned to the PUBLISHED 10.3 / 1.6 / 0.5)", pc(before.d1), pc(before.d7), pc(before.d30), before.d1 / med.d1, before.d7 / med.d7)
say("  The house didn't get worse: the old yardstick was far kinder than the published median. Measured against the")
say("  real median, the same house keeps about as many times more players as before; it's the baseline that dropped.")
say("")
say("What can't be known here: real players (the Creator Dashboard's D1/D7/D30 replace every figure above once the game is live),")
say("a console playtest, Creator Hub data, and what friends across servers actually do. Compare builds with this; never forecast with it.")

---------------------------------------------------------------------------------------------------
-- Checks
---------------------------------------------------------------------------------------------------
check("tuned: the median game keeps the published median on day 1 (within 10%)", near(med.d1, MEDIAN.d1, 0.10), med.d1)
check("...on day 7 (within 20%)", near(med.d7, MEDIAN.d7, 0.20), med.d7)
check("...and on day 30 (within 35%: it's 1 in 200)", near(med.d30, MEDIAN.d30, 0.35), med.d30)
check("tuned: the top-1% game keeps the published top 1% on day 7 (within 15%)", near(top.d7, TOP1.d7, 0.15), top.d7)
check("the check: the top game's day 1 and day 30 land within half of the published (not tuned)", near(top.d1, TOP1.d1, 0.5) and near(top.d30, TOP1.d30, 0.5), string.format("%.3f %.3f", top.d1, top.d30))
check("the median game's payers are what it was tuned to (within 15%)", near(med.payers, A.payers, 0.15), med.payers)
local kindsOk, devOk = true, true
for _, k in KINDS do
	local t = now.byKind[k.id]
	kindsOk = kindsOk and t ~= nil and math.abs(t.n / now.n - k.share) < 0.01
	local w = 0
	for _, l in LEVERS do
		w += k.w[l]
	end
	kindsOk = kindsOk and math.abs(w - 7) < 1e-9
end
for _, dv in DEVICES do
	local t = now.byDevice[dv.id]
	devOk = devOk and t ~= nil and math.abs(t.n / now.n - dv.share) < 0.01
end
check("the six kinds of player come in their shares, each weighing the levers alike in total", kindsOk)
check("the four devices come in their shares (mobile 80, PC 17, console 3)", devOk)
check("the same rolls give the same answer", simulate({ s = B142 }, P, 3000, 99).d7 == simulate({ s = B142 }, P, 3000, 99).d7)
local mono = true
for _, x in lever do
	mono = mono and x.hi.d7 >= x.lo.d7 - 0.002
end
check("better on any lever never keeps fewer players on day 7", mono)
local ruleCount, weeksOk = 0, #WeeklyContent.Weeks >= 13
for _ in WeeklyContent.Rules do
	ruleCount += 1
end
for _, w in WeeklyContent.Weeks do
	weeksOk = weeksOk and #w.rules == 7 and type(w.prize) == "string" and type(w.spotlight) == "string"
end
check("the scorecard is what the code has: a living house that's on, 13 weeks of 7 rules, 6 pieces a day", LivingHouse.enabled() and weeksOk and ruleCount >= 7 and LivingHouse.huntCount() == 6, ruleCount)
local heldOn = true
for key in ProductConfig.Held do
	heldOn = heldOn and Config.get("Store.hold." .. key) == true
end
check("...and a lean store: eleven products held back by default", HELD == 11 and heldOn)
check("Build 144 keeps more players than Build 138 on days 7 and 30", now.d7 > before.d7 and now.d30 > before.d30)
check("...and at least as many as Build 143, and 143 as 142 (nothing added takes anything away)", now.d7 >= results.b143.d7 - 0.002 and now.d30 >= results.b143.d30 - 0.002 and results.b143.d7 >= results.b142.d7 - 0.002 and results.b143.d30 >= results.b142.d30 - 0.002)
check("...and every build in between keeps at least as many on day 7 as the one before", results.b139.d7 >= before.d7 - 0.002 and results.b140.d7 >= results.b139.d7 - 0.002 and results.b141.d7 >= results.b140.d7 - 0.002 and now.d7 >= results.b141.d7 - 0.002)
check("no build of this house is reported above a top-1% game on day 30", now.d30 <= top.d30 + 0.003, now.d30)
check("most of the sensitivity runs retune to the same published anchors", sensOk >= #ASSUME * 2 - 3, sensOk)
check("regulars: a top-1% game makes more of them, and keeps more of them, than a median game", long.top.everRegular > long.median.everRegular and long.top.back >= long.median.back, string.format("%.3f %.3f", long.top.everRegular, long.top.back))
check("regulars: the long run agrees with the short one on day 30 (same rolls, a week smoothed: within 25%)", near(long.b144.w30, (now.curve[27] + now.curve[30] + now.d30) / 3, 0.25), long.b144.w30)
check("regulars: nobody plays more than every day (a regular week is 4 to 7 days)", long.top.regularWeeks <= 13 and long.top.back <= 1)
check("the tuning settles inside its bounds (the loop wears: wear isn't pinned at zero)", P.FADE > 0.05 and P.DECAY > 0, P.FADE)

pcall(function()
	fs.writeFile("tests/population.out.txt", table.concat(lines, "\n") .. "\n")
end)
print(table.concat(lines, "\n"))
H.finish()
