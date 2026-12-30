-- How a player's money grows, as a model: rounds, cocoons, pets and spending on whatever pays back
-- soonest, over some hours. A model, not real players. lune run tests/money.luau [hours] [players] [keep]
-- (keep: nobody trades pets up, to see what trading does. plain: without extra goals, mastery and the book.)
local Load = require("./load")
local process = require("@lune/process")
local Goals, Mastery = Load.module("src/shared/Goals"), Load.module("src/shared/Mastery")
local Silk = Load.module("src/shared/Silk")
local Economy, Config, Pets = Load.module("src/shared/Economy"), Load.module("src/shared/Config"), Load.module("src/shared/Pets")
local E = Config.Economy
local hours, players = tonumber(process.args[1]) or 3, tonumber(process.args[2]) or 200
local random = Load.Random.new(7)
local marks = { 5, 10, 20, 30, 60, 120, 180, 300, 600, 1200, 1800, 2400, 3600, 4800, 6000 }
local sums, bought = {}, {}
-- (What's sold for money, cheapest first.)
local weapons, arms = {}, {}
for name, w in Config.Weapons do
	if not w.premium then
		table.insert(weapons, w.price)
		arms[w.order] = name
	end
end
table.sort(weapons)
-- What there is to want after each trip, from the tenth minute to the sixtieth.
local want = { trips = 0, bought = 0, near = 0, far = 0, longest = 0 }
local function rarityOf()
	-- (A season's cocoon is in about a third of rounds, one of the four there.)
	if random:NextNumber() < Config.Season.chance * 0.3 then
		return "Frostlight"
	end
	-- (About one in five they win is the round's prize: everybody's after that one. In a Cocoon Storm
	-- there are two of them.)
	local prize = random:NextNumber() < 0.2 * (1 + (Config.Storm.prizes - 1) * Config.Storm.lasts / Config.Storm.every)
	local order, all = {}, 0
	for name, x in Config.Rarities do
		all += if prize then x.prize or 0 else x.chance
		if not x.season then
			order[x.order] = name
		end
	end
	local r = random:NextNumber() * all
	for _, name in order do
		r -= if prize then Config.Rarities[name].prize or 0 else Config.Rarities[name].chance
		if r <= 0 then
			return name
		end
	end
	return "Common"
end
for _ = 1, players do
	local s = { money = 60, pets = { { uid = 1, id = Pets.inside("Common", random:NextNumber()).id, level = 1 } }, spaces = E.spaces, rides = 0, levels = { 0, 0, 0, 0 }, weapons = 1, abilities = {}, styles = {}, stars = 0, found = {}, shine = { Gold = {}, Starlit = {} }, mastery = {}, extra = 0 }
	s.silk = { n = 0, spun = 0 }
	local late = process.args[3] ~= "plain"
	local function income()
		return Economy.income(s.pets, s.spaces, Economy.lift(s))
	end
	local t, uid, opening = 60, 1, {}
	local at, dry = 1, 0
	local function first(name)
		bought[name] = bought[name] or {}
		table.insert(bought[name], t)
	end
	while t < hours * 3600 do
		-- One trip: up, a round, back, and a look round the base.
		local trip = 105 + 45
		local got, left = 0, {}
		s.money -= Economy.ride(s.rides, s.money)
		s.rides += 1
		local won = random:NextNumber() < 0.62
		s.money += Economy.roundPay(E.pay.round + E.pay.second * math.min(E.pay.secondsMost, random:NextNumber(5, 60)) + (if won then E.pay.win else 0), income())
		if won then
			local rarity = rarityOf()
			table.insert(opening, { at = t + trip + Config.Rarities[rarity].open, rarity = rarity })
		end
		-- (And the cocoon they're spinning: 45 to 95 silk a round, about what the stand-ins make of one.)
		for _, rarity in Silk.add(s.silk, random:NextInteger(45, 95)) do
			table.insert(opening, { at = t + trip + Config.Rarities[rarity].open, rarity = rarity })
		end
		s.money += income() * trip
		t += trip
		if late then
			-- (An extra goal every three or four rounds: the day's own three come first. And a round's worth of
			-- mastery with whichever weapon they've got to.)
			if random:NextNumber() < 0.28 then
				s.extra += 1
				s.money += Goals.morePay(income())
				local gift = Goals.gift(s.extra)
				if gift then
					table.insert(opening, { at = t + Config.Rarities[gift].open, rarity = gift })
				end
			end
			local with = arms[math.min(#arms, s.weapons)]
			local was = Mastery.rank(s.mastery[with])
			s.mastery[with] = (s.mastery[with] or 0) + Mastery.gain(with, 12, 1, if won then 1 else 0)
			if Mastery.rank(s.mastery[with]) > was then
				s.money += income() * Config.Mastery.pay
			end
		end
		for k = #opening, 1, -1 do
			if opening[k].at <= t then
				uid += 1
				local new = { uid = uid, id = Pets.inside(opening[k].rarity, random:NextNumber()).id, level = 1, finish = Pets.finish(random:NextNumber()) }
				table.insert(s.pets, new)
				s.found[new.id] = 1
				if late then
					if new.finish and not s.shine[new.finish][new.id] then
						s.shine[new.finish][new.id] = true
						s.money += income() * E.stampPay
					end
				end
				table.remove(opening, k)
			end
		end
		-- Five that aren't on show go for a cocoon of the next kind.
		local again = process.args[3] ~= "keep"
		while again do
			again = false
			for _, rarity in Economy.RARITIES do
				local list = Economy.tradable(s.pets, 0, rarity)
				if #s.pets >= s.spaces + Config.Trade and #list >= Config.Trade then
					for k = 1, Config.Trade do
						table.remove(s.pets, table.find(s.pets, list[k]))
					end
					local better = Economy.nextKind(rarity)
					table.insert(opening, { at = t + Config.Rarities[better].open, rarity = better })
					first("trade for " .. better)
					again = true
					break
				end
			end
		end
		-- (The ones that would never be on show are sold, as anybody would.)
		if #s.pets > s.spaces + 12 then
			local list = Economy.sorted(s.pets)
			for k = s.spaces + 9, #list do
				s.money += Economy.petSells(list[k])
			end
			s.pets = table.move(list, 1, s.spaces + 8, 1, {})
		end
		-- Spend: a stand if a pet is waiting for one, the best pets' levels, then training and weapons.
		for _ = 1, 12 do
			local options = {}
			local sp = Economy.spacePrice(s.spaces)
			if sp and #s.pets > s.spaces then
				table.insert(options, { sp, "stand", function() s.spaces += 1 end })
			end
			for _, p in Economy.shown(s.pets, s.spaces) do
				local price = Economy.petPrice(p)
				if price then
					table.insert(options, { price * 1.2, "pet level", function() p.level += 1 end, price })
				end
			end
			for k = 1, 4 do
				local price = Economy.trainPrice(s.levels[k])
				if price then
					table.insert(options, { price, "training", function()
						s.levels[k] += 1
						local gift = Economy.milestone(s.levels[k])
						if gift then
							table.insert(opening, { at = t + Config.Rarities[gift].open, rarity = gift })
						end
					end })
				end
			end
			local all, most = Economy.trained(s.levels, s.stars)
			local star = Economy.starPrice(s.stars)
			if star and all >= most then
				table.insert(options, { star, "star", function()
					s.stars += 1
					table.insert(opening, { at = t + 600, rarity = Config.Stars.gift })
				end })
			end
			local w = weapons[s.weapons + 1]
			if w then
				table.insert(options, { w, "weapon", function() s.weapons += 1 end })
			end
			-- (The cheapest ability, or trail or aura, they don't have: worth it to look at, not for pay.)
			local ability, style = nil, nil
			for name, a in Config.Abilities do
				if not a.premium and not s.abilities[name] and (not ability or a.price < ability[1]) then
					ability = { a.price, "ability", function() s.abilities[name] = true end }
				end
			end
			for name, a in Config.Styles do
				if a.price > 0 and not s.styles[name] and (not style or a.price * 2 < style[1]) then
					style = { a.price * 2, "style", function() s.styles[name] = true end, a.price }
				end
			end
			if ability then
				table.insert(options, ability)
			end
			if style then
				table.insert(options, style)
			end
			table.sort(options, function(a, b)
				return a[1] < b[1]
			end)
			local o = options[1]
			left = options
			local price = o and (o[4] or o[1])
			if not o or s.money < price + E.ride then
				break
			end
			s.money -= price
			o[3]()
			first(o[2])
			got += 1
		end
		if t >= 600 and t <= 3600 then
			-- (Near: within two more trips like this one. Worth saving for: within three to fifteen.)
			local earned = math.max(1, income() * trip)
			local near, far = 0, 0
			for _, o in left do
				local trips = ((o[4] or o[1]) - s.money) / earned
				near += if trips <= 2 then 1 else 0
			end
			-- (Anything in the shops counts for that, not only the cheapest.)
			local function save(price)
				local trips = (price - s.money) / earned
				far += if trips > 2 and trips <= 15 then 1 else 0
			end
			for k = s.weapons + 1, #weapons do
				save(weapons[k])
			end
			for name, a in Config.Abilities do
				if not a.premium and not s.abilities[name] then
					save(a.price)
				end
			end
			for name, a in Config.Styles do
				if a.price > 0 and not s.styles[name] then
					save(a.price)
				end
			end
			dry = if got > 0 then 0 else dry + 1
			want.trips += 1
			want.bought += if got > 0 then 1 else 0
			want.near += if near > 0 then 1 else 0
			want.far += if far > 0 then 1 else 0
			want.longest = math.max(want.longest, dry)
		end
		while marks[at] and t >= marks[at] * 60 do
			sums[at] = sums[at] or { income = {}, bought = 0, top = 0, n = 0 }
			local m = sums[at]
			table.insert(m.income, income())
			m.stars = (m.stars or 0) + s.stars
			m.top += (s.levels[1] + s.levels[2] + s.levels[3] + s.levels[4]) / 4
			m.pets = (m.pets or 0) + #s.pets
			m.spaces = (m.spaces or 0) + s.spaces
			m.weapons = (m.weapons or 0) + s.weapons
			for _ in s.abilities do
				m.abilities = (m.abilities or 0) + 1
			end
			for _ in s.styles do
				m.styles = (m.styles or 0) + 1
			end
			m.n += 1
			at += 1
		end
	end
end
for k, m in sums do
	table.sort(m.income)
	print(string.format("%3d min: income $%.1f/s typical ($%.1f to $%.1f), %.1f pets, %.1f stands, training level %.1f, %.1f weapons, %.1f abilities, %.1f styles, %.1f stars", marks[k], m.income[#m.income // 2 + 1], m.income[#m.income // 10 + 1], m.income[#m.income * 9 // 10 + 1], m.pets / m.n, m.spaces / m.n, m.top / m.n, m.weapons / m.n, (m.abilities or 0) / m.n, (m.styles or 0) / m.n, m.stars / m.n))
end
print(string.format("minutes 10 to 60: something bought after %d%% of trips (longest without: %d trips), something within two trips after %d%%, something to save for (three to fifteen) after %d%%", 100 * want.bought / want.trips, want.longest, 100 * want.near / want.trips, 100 * want.far / want.trips))
for name, list in bought do
	table.sort(list)
	print(string.format("%s: %.1f bought each", name, #list / players))
end
