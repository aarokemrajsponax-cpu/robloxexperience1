-- Each kind of giant's own attack (Config.Unleash.signs, Shared/Signature): that it's marked before it lands and lands
-- where it's marked, that it can be run out of, that nobody's hit by two things at once, what a bubble and a shield are
-- worth against it, that the rarer the pet the worse it is, and that a screen has nothing of it left afterwards.
local Load = require("./load")
local Arena = require("./arena")
local Vector3 = Load.Vector3
local Config = Load.module("src/shared/Config")
local Match = Load.module("src/server/Match")
local Pets = Load.module("src/shared/Pets")
local Room = Load.module("src/shared/Room")
local Signature = Load.module("src/shared/Signature")
local Stats = Load.module("src/shared/Stats")
local U, DT = Config.Unleash, 0.1
local passed, failed = 0, 0
local function check(name, ok, got)
	if ok then
		passed += 1
	else
		failed += 1
		print("FAIL " .. name .. (if got ~= nil then "  (" .. tostring(got) .. ")" else ""))
	end
end
local r = Load.Random.new(77)
-- One pet of each kind, in order.
local PET = {}
for _, p in Pets.list do
	local order = Config.Rarities[p.rarity].order
	PET[order] = PET[order] or p.id
end

-- The numbers.
do
	for _, name in { "time", "reach", "throw", "damage", "swipeReach", "swipeDamage", "swipeGrip", "leads", "draws", "first", "run", "loosens", "tall" } do
		local list, up = U[name], true
		for k = 2, 10 do
			up = up and list[k] >= list[k - 1]
		end
		check("rarer is never worse: " .. name, #list == 10 and up and list[10] > list[1])
	end
	local sooner, tougher, worse, shouted = true, true, true, {}
	for k = 1, 10 do
		local s = U.signs[k]
		if k > 1 then
			local b = U.signs[k - 1]
			sooner = sooner and U.swipeEvery[k] <= U.swipeEvery[k - 1]
			tougher = tougher and U.tough[k] <= U.tough[k - 1]
			worse = worse and s.damage >= b.damage and s.grip >= b.grip
		end
		check(s.name .. ": nobody's out from one blow of it", s.damage < 50 and s.damage + U.damage[k] + U.swipeDamage[k] < 100, s.damage)
		check(s.name .. ": said in a few short words", #s.name <= 13 and #s.says <= 26 and #s.does <= 28 and shouted[s.name] == nil)
		shouted[s.name] = true
	end
	check("...and its paws come quicker, it's harder to hurt whoever it's with, and its own attack's worse", sooner and tougher and worse and #U.signs == 10)
	local odd = 0
	for _, p in Pets.list do
		local rank = Signature.rank(p.id .. ":Gold+Molten")
		odd += if U.signs[rank] and rank == math.clamp(math.floor(Config.Rarities[p.rarity].order + 0.5), 1, 10) then 0 else 1
	end
	check("every pet there is has one, the seasons' and Vespera's too", odd == 0 and Signature.rank(nil) == 1 and Signature.rank("nobody") == 1, odd)
end

-- Where it lands: somebody who sees it, and runs, is out of it; even with their hands full.
do
	Room.use("Garden")
	for rank = 1, 10 do
		local s = U.signs[rank]
		local tried, out, soonest = 0, 0, math.huge
		for seed = 1, 12 do
			local at, a = Vector3.new(0, 0, 0), r:NextNumber(0, 6.28)
			local look = Vector3.new(math.sin(a), 0, math.cos(a))
			local plan = Signature.plan(rank, at, look, seed, { at + Vector3.new(6, 0, 0), at + Vector3.new(-9, 0, 4) })
			for _, strike in plan.strikes do
				soonest = math.min(soonest, strike.lands - strike.mark)
			end
			for _ = 1, 25 do
				local b, far = r:NextNumber(0, 6.28), math.sqrt(r:NextNumber()) * (if s.hitsAll then 60 else 14)
				local feet = at + Vector3.new(math.sin(b) * far, 0, math.cos(b) * far)
				-- (As a stand-in does: a third of a second to take it in, and then the nearest way out, again and again.)
				local hit, ahead = false, {}
				for t = 0, plan.long + 0.1, 0.05 do
					local to = if t > 0.35 then Signature.out(plan, feet, t, t + 2.6) else nil
					if s.pulls and t > 0.35 and feet.Magnitude < s.reach + 3 then
						to = feet * (20 / math.max(0.1, feet.Magnitude))
					end
					if to and (to - feet).Magnitude > 0.1 then
						feet += (to - feet).Unit * math.min((to - feet).Magnitude, 16 * 0.72 * 0.05)
					end
					if s.pulls and t < s.warn and feet.Magnitude > 2 and math.floor((t - s.from) / s.every) ~= math.floor((t - 0.05 - s.from) / s.every) and t >= s.from then
						feet -= feet.Unit * s.tug
					end
					for k, strike in plan.strikes do
						local comes = Signature.when(strike, feet)
						hit = hit or (ahead[k] == true and comes ~= nil and comes <= t)
						ahead[k] = comes ~= nil and comes > t
					end
				end
				tried += 1
				out += if hit then 0 else 1
			end
		end
		check(s.name .. ": marked well before any of it lands", soonest >= 0.85, soonest)
		check(s.name .. ": with a cocoon in their hands, whoever sees it can get out of it", out / tried >= 0.9, string.format("%.0f%%", out / tried * 100))
	end
end

-- Out in the arena, for real.
local function field(n, seed)
	Room.use("Garden")
	local f = { now = 100, left = 80, events = {}, bodies = {} }
	f.match = Match.new(Load.Random.new(seed or 5), function(e)
		table.insert(f.events, { at = f.now, e = e })
	end)
	for k = 1, n do
		local b = Arena.body("f" .. k, false, Vector3.new(-30 + k * 2, 0, 74 - k * 5))
		f.bodies[k] = b
		f.match:addFighter(b, Stats.level(0), k)
	end
	for id = 1, 3 do
		f.match:addThing({ id = id, rarity = "Common", at = Vector3.new(60, 0, -50 + id * 4) })
	end
	f.match:open()
	f.contest = f.match.contest
	function f.step(seconds)
		for _ = 1, math.floor(seconds / DT + 0.5) do
			f.now += DT
			f.left -= DT
			for _, b in f.bodies do
				b.step(DT)
			end
			f.match:step(f.now, DT, f.left)
		end
	end
	function f.let(rank)
		f.match.pets.f1 = PET[rank] .. ":"
		for _, fighter in f.contest.fighters do
			fighter.bubbleUntil = 0
		end
		f.contest:fill("f1", 100, f.now)
		f.match:press("f1", "unleash", f.now)
	end
	function f.all(kind)
		local list = {}
		for _, x in f.events do
			if x.e.kind == kind then
				table.insert(list, x)
			end
		end
		return list
	end
	return f
end

local costs = {}
for rank = 1, 10 do
	local s = U.signs[rank]
	local marked, struck, twice, wrong, cost, hits, late = 0, 0, 0, 0, 0, 0, math.huge
	for seed = 1, 6 do
		local f = field(6, seed)
		f.let(rank)
		f.step(U.rise + U.time[rank] + 0.6)
		local signs = f.all("sign")
		marked += #signs
		for _, x in f.all("struck") do
			struck += 1
			hits += #x.e.hits
			wrong += if #x.e.hits == #x.e.points and #x.e.hits > 0 then 0 else 1
			-- (The one it was told by: with a few on the way at once, the first of them.)
			local since = 0
			for _, y in signs do
				since = if y.at < x.at and x.at - y.at < 5.4 then math.max(since, x.at - y.at) else since
			end
			late = math.min(late, since)
		end
		-- (Everybody it has hurt: never again within the moment that's theirs.)
		local last = {}
		for _, x in f.all("hurt") do
			if x.e.weapon == "Giant" then
				twice += if last[x.e.target] and x.at - last[x.e.target] < U.mercy - 0.01 then 1 else 0
				last[x.e.target] = x.at
				cost += x.e.amount
			end
		end
		check(s.name .. ": gone when the giant goes", next(f.match.giants) == nil)
	end
	check(s.name .. ": told to every screen before it's done to anybody", marked >= 6 and struck > 0 and late >= 0.8, marked .. " " .. struck .. " " .. late)
	check(s.name .. ": ...and who it hit, and where they'll land", wrong == 0, wrong)
	check(s.name .. ": nobody's hit by a giant twice in a moment", twice == 0, twice)
	costs[rank] = cost
end
-- (What the whole giant does, stomp and paws and all, to five people who only stand there.)
do
	local function of(a, b)
		local sum = 0
		for k = a, b do
			sum += costs[k]
		end
		return sum / (b - a + 1)
	end
	check("the rarer, the more it does", of(1, 3) < of(4, 6) and of(4, 6) < of(7, 10) * 1.15 and of(8, 10) > of(1, 3) * 1.3 and of(8, 10) < of(1, 3) * 3, table.concat(costs, " "))
end

-- What keeps you safe.
for rank = 1, 10 do
	local f = field(4, 9)
	f.let(rank)
	f.step(U.rise + 0.2)
	local at = f.bodies[2].at
	f.contest.fighters.f2.bubbleUntil = f.now + 30
	f.contest:give("f3", "Shield", f.now + 30)
	f.contest.fighters.f3.soaks = 99
	f.contest.fighters.f4.outUntil = f.now + 30
	local health = { f.contest.fighters.f2.health, f.contest.fighters.f3.health, f.contest.fighters.f4.health }
	f.step(0.8)
	local flew = { f.bodies[2].flights or 0, f.bodies[3].flights or 0 }
	at = f.bodies[2].at
	f.step(U.time[rank])
	check(U.signs[rank].name .. ": a bubble and a shield are as good against it as against anything", f.contest.fighters.f2.health >= health[1] and f.contest.fighters.f3.health >= health[2] and (f.bodies[2].flights or 0) == flew[1] and (f.bodies[3].flights or 0) == flew[2], f.contest.fighters.f2.health .. " " .. f.contest.fighters.f3.health)
	check(U.signs[rank].name .. ": ...they aren't moved by it either, and whoever's out is left alone", (f.bodies[2].at - at).Magnitude < 0.5 and f.contest.fighters.f4.health == health[3], f.bodies[2].at - at)
end

-- Whoever's giant it is goes down in the middle of it: so does it.
for rank = 1, 10 do
	local f = field(4, 3)
	f.let(rank)
	for _ = 1, 60 do
		if #f.all("sign") > 0 then
			break
		end
		f.step(DT)
	end
	f.step(0.3)
	f.contest.fighters.f1.bubbleUntil = 0
	f.contest:harm("f2", "f1", 900, 0, f.now)
	f.events = {}
	f.step(5)
	check(U.signs[rank].name .. ": knock out whoever's giant it is, and none of it lands", #f.all("sign") == 0 and #f.all("struck") == 0 and next(f.match.giants) == nil)
end

-- A screen. Every one of them, on a phone: how much there is of it, and what's left after.
do
	local Bodies, Effects = Load.module("src/server/Services/Bodies"), Load.module("src/client/Fx/Effects")
	local GiantView, Blast = Load.module("src/client/Views/GiantView"), Load.module("src/client/Fx/Blast")
	local Workspace = Load.dm:GetService("Workspace")
	local function count(name)
		local found, n = Workspace:FindFirstChild(name), 0
		for _, d in if found then found:GetDescendants() else {} do
			n += if d:IsA("BasePart") and d.CFrame.Position.Y < 1000 then 1 else 0
		end
		return n
	end
	local function show(rank, few, cut)
		GiantView.few = few
		local me = Bodies.bot("g" .. rank, Config.Bots.cast[1].name, Workspace, nil, Config.Bots.cast[1]).model
		me:PivotTo(Load.CFrame.new(-50, 3, 60))
		me:SetAttribute("Pet", PET[rank] .. ":")
		local ends = U.rise + U.time[rank]
		me:SetAttribute("Unleashed", 1000 + ends)
		local most, sent, slowest, all, frames = 0, 0, 0, 0, 0
		local s = U.signs[rank]
		for t = 0, ends + 7, 1 / 30 do
			Load.clock += 1 / 30
			if cut and t > U.rise + U.signAfter + cut then
				me:SetAttribute("Unleashed", nil)
			end
			if t >= U.rise + U.signAfter + sent * (s.every or 1) and sent < (s.volleys or 1) then
				sent += 1
				local at = Vector3.new(-30, 0, 60)
				GiantView.sign(me, at, Vector3.new(1, 0, 0), 5 + sent, { at, at + Vector3.new(8, 0, -8), at + Vector3.new(-4, 0, 12) })
			end
			local from = os.clock()
			GiantView.step(Load.clock, 1000 + t, 1 / 30, { me }, me, Vector3.new(-66, 9, 60))
			Effects.step(nil, 1 / 30)
			local took = os.clock() - from
			all += took
			frames += 1
			slowest = math.max(slowest, took)
			most = math.max(most, count("Unleashed") + count("Blast"))
		end
		local pool = Workspace:FindFirstChild("Blast")
		local left = count("Unleashed") + count("Blast") + (if pool then #pool:GetDescendants() else 0)
		local busy = Blast.busy()
		GiantView.clear()
		me:Destroy()
		return most, left, busy, all / frames * 1000, slowest * 1000
	end
	local worst, heaviest = 0, 0
	for rank = 1, 10 do
		local most, left, busy, each, slowest = show(rank, true)
		worst, heaviest = math.max(worst, most), math.max(heaviest, each)
		check(U.signs[rank].name .. ": on a phone, no more than 520 pieces with the giant and all", most <= 520, most)
		check(U.signs[rank].name .. ": ...and nothing of it left when it's over", left == 0 and not busy, left)
		local big = show(rank, false)
		print(string.format("%-14s %d pieces on a phone, %d on a desktop; %.2f ms a frame here, %.1f the slowest", U.signs[rank].name, most, big, each, slowest))
		local _, after, still = show(rank, true, 0.5)
		check(U.signs[rank].name .. ": ...nor if the giant goes in the middle of it", after == 0 and not still, after)
	end
	GiantView.few = false
	check("no Highlights or lamps left about", #Workspace:GetDescendants() >= 0 and (function()
		for _, d in Workspace:GetDescendants() do
			if d:IsA("Highlight") or (d:IsA("PointLight") and d:FindFirstAncestor("Blast")) then
				return false
			end
		end
		return true
	end)())
end

print(string.format("%d passed, %d failed", passed, failed))
if failed > 0 then
	require("@lune/process").exit(1)
end
