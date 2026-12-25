-- How a player's money grows, as a model: rounds, cocoons, pets and spending on whatever pays back
-- soonest, over some hours. A model, not real players. lune run tests/money.luau [hours] [players]
local Load = require("./load")
local process = require("@lune/process")
local Economy, Config, Pets = Load.module("src/shared/Economy"), Load.module("src/shared/Config"), Load.module("src/shared/Pets")
local E = Config.Economy
local hours, players = tonumber(process.args[1]) or 3, tonumber(process.args[2]) or 200
local random = Load.Random.new(7)
local marks = { 5, 10, 20, 30, 60, 120, 180, 300 }
local sums, bought = {}, {}
local function rarityOf()
	-- (A season's cocoon is in about a third of rounds, one of the four there.)
	if random:NextNumber() < Config.Season.chance * 0.3 then
		return "Frostlight"
	end
	local r = random:NextNumber() * 100
	local order = {}
	for name, x in Config.Rarities do
		if not x.season then
			order[x.order] = name
		end
	end
	for _, name in order do
		r -= Config.Rarities[name].chance
		if r <= 0 then
			return name
		end
	end
	return "Common"
end
for _ = 1, players do
	local s = { money = 60, pets = { { uid = 1, id = Pets.inside("Common", random:NextNumber()).id, level = 1 } }, spaces = E.spaces, rides = 0, levels = { 0, 0, 0, 0 }, weapons = 1, abilities = {}, styles = {} }
	local t, uid, opening = 60, 1, {}
	local at = 1
	local function first(name)
		bought[name] = bought[name] or {}
		table.insert(bought[name], t)
	end
	while t < hours * 3600 do
		-- One trip: up, a round, back, and a look round the base.
		local trip = 105 + 45
		s.money -= Economy.ride(s.rides, s.money)
		s.rides += 1
		local won = random:NextNumber() < 0.62
		s.money += Economy.roundPay(E.pay.round + E.pay.second * math.min(E.pay.secondsMost, random:NextNumber(5, 60)) + (if won then E.pay.win else 0), Economy.income(s.pets, s.spaces))
		if won then
			local rarity = rarityOf()
			table.insert(opening, { at = t + trip + Config.Rarities[rarity].open, rarity = rarity })
		end
		s.money += Economy.income(s.pets, s.spaces) * trip
		t += trip
		for k = #opening, 1, -1 do
			if opening[k].at <= t then
				uid += 1
				table.insert(s.pets, { uid = uid, id = Pets.inside(opening[k].rarity, random:NextNumber()).id, level = 1, finish = Pets.finish(random:NextNumber()) })
				table.remove(opening, k)
			end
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
					table.insert(options, { price, "training", function() s.levels[k] += 1 end })
				end
			end
			local w = ({ 0, 600, 2500, 8000, 20000 })[s.weapons + 1]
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
			local price = o and (o[4] or o[1])
			if not o or s.money < price + E.ride then
				break
			end
			s.money -= price
			o[3]()
			first(o[2])
		end
		while marks[at] and t >= marks[at] * 60 do
			sums[at] = sums[at] or { income = {}, bought = 0, top = 0, n = 0 }
			local m = sums[at]
			table.insert(m.income, Economy.income(s.pets, s.spaces))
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
	print(string.format("%3d min: income $%.1f/s typical ($%.1f to $%.1f), %.1f pets, %.1f stands, training level %.1f, %.1f weapons, %.1f abilities, %.1f styles", marks[k], m.income[#m.income // 2 + 1], m.income[#m.income // 10 + 1], m.income[#m.income * 9 // 10 + 1], m.pets / m.n, m.spaces / m.n, m.top / m.n, m.weapons / m.n, (m.abilities or 0) / m.n, (m.styles or 0) / m.n))
end
for name, list in bought do
	table.sort(list)
	print(string.format("%s: %.1f bought each", name, #list / players))
end
