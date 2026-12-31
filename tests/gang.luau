-- What keeps somebody's first few battles from being quiet: the others ganging up, coming for whoever's
-- standing about, a second wind for whoever's been robbed, and what they all say while they're at it.
-- lune run tests/gang.luau
local Arena = require("./arena")
local Person = require("./person")
local Load = require("./load")
local check = Load.check
local Config = Load.module("src/shared/Config")
local Room = Load.module("src/shared/Room")

---------------------------------------------------------------------------------------------------
-- After that they gang up; and nobody gets to stand about (Server/Rival, Server/Match)
---------------------------------------------------------------------------------------------------
do
	local G, I = Config.First.gang, Config.Bots.idle
	local N, gangs, twice, beaten, unpaid, rages, unzoomed, wrong = 20, 0, 0, 0, 0, 0, 0, nil
	for s = 1, N do
		Room.use(Room.ORDER[s % #Room.ORDER + 1])
		local battle, count, won = 2 + s % 4, 0, false
		local m
		local due = false
		_, m = Arena.round({ seed = s, levels = { 0, 0, 0, 0, 0, 0, 0 }, people = 1, objects = 4, first = battle, fresh = battle <= 2, ease = Config.First.ease[battle], level = 0.2, drive = Person.new("f1", 0.5, s).drive, onEvent = function(e)
			if e.kind == "gang" then
				count += 1
				if e.target ~= "f1" or e.amount < 2 or e.amount > G.most[math.min(battle, #G.most)] then
					wrong = battle .. ": " .. tostring(e.amount)
				end
			elseif e.kind == "gangBeat" then
				won = true
			elseif e.kind == "rage" then
				rages += 1
				due = true
			end
		end, watch = function(match, _, now)
			if due then
				due = false
				unzoomed += if match.contest:has("f1", "Zoom", now + G.long / 2) then 0 else 1
			end
		end })
		gangs += if count > 0 then 1 else 0
		twice += if count > 1 then 1 else 0
		beaten += if won then 1 else 0
		unpaid += if (m.bonus.f1 or 0) ~= (if won then G.pay else 0) then 1 else 0
	end
	print(string.format("  battles 2 to 5: ganged up on in %d of %d, beat them %d, revenge %d times", gangs, N, beaten, rages))
	check("in the next few, several of them come at once, more often than not", gangs >= N * 0.4 and wrong == nil, gangs .. " " .. tostring(wrong))
	check("...once in a round, and no more", twice == 0, twice)
	check("...and whoever keeps hold of it is paid for that, once", unpaid == 0 and beaten > 0, unpaid .. " " .. beaten)
	check("robbed of it, they see red: faster for a bit", rages > 0 and unzoomed == 0, rages .. " " .. unzoomed)

	-- Somebody who never touches a thing.
	local function idle(first, seed)
		local told, hits = 0, 0
		local _, m = Arena.round({ seed = seed, levels = { 0, 0, 0, 0, 0, 0 }, people = 1, objects = 3, first = first, fresh = first ~= nil, onEvent = function(e)
			told += if e.kind == "hunt" and e.power == "idle" then 1 else 0
			hits += if e.kind == "hurt" and e.target == "f1" then 1 else 0
		end })
		return told, hits, m
	end
	local least, most, left, all = math.huge, 0, 0, {}
	for s = 1, 6 do
		Room.use(Room.ORDER[s % #Room.ORDER + 1])
		local told, hits, m = idle(if s <= 2 then 1 elseif s <= 4 then 2 else nil, s)
		table.insert(all, hits)
		least, most = math.min(least, hits), math.max(most, told)
		for id, brain in m.brains do
			left += if brain.sent == "f1" and m.prods[id] == nil then 1 else 0
		end
	end
	print("  idle: hit " .. table.concat(all, " "))
	check("standing there doing nothing gets you hit, in any round", least >= 5, least)
	check("...and they're told so, but not over and over", most >= 1 and most <= I.told, most)
	check("...and nobody's left chasing them for ever", left == 0, left)
end

---------------------------------------------------------------------------------------------------
-- Nobody goes home from their first few having held nothing at all (Server/Rival: one of them trips)
---------------------------------------------------------------------------------------------------
do
	local U = Config.First.fumble
	local none, most, after, kept = 0, 0, 0, 0
	for s = 1, 10 do
		Room.use(Room.ORDER[s % #Room.ORDER + 1])
		local battle, n = if s <= 7 then (s - 1) % 5 + 1 else 5 + s, 0
		Arena.round({ seed = 40 + s, levels = { 0, 0, 0, 0, 0, 0 }, people = 1, objects = 3, first = battle, fresh = battle <= 2, watch = function(match)
			-- (Somebody who's never still, and never picks a thing up.)
			match.still.f1 = nil
			for _, brain in match.brains do
				after += if battle > 5 and brain.visits then 1 else 0
			end
		end, onEvent = function(e)
			if e.kind == "fumble" and e.target == "f1" then
				n += 1
				kept += if e.who == "f1" or not e.object then 1 else 0
			end
		end })
		none += if battle <= 5 and n == 0 then 1 else 0
		most = math.max(most, n)
		after += if battle > 5 then n else 0
	end
	check("empty-handed all this time: one of them comes by and trips, in every one of the first few battles", none == 0 and kept == 0, none .. " " .. kept)
	check("...twice at most, and never once they know how it goes", most <= U.most and after == 0, most .. " " .. after)
end

---------------------------------------------------------------------------------------------------
-- What the computer players say (Client/Views/Banter)
---------------------------------------------------------------------------------------------------
do
	local Banter = Load.module("src/client/Views/Banter")
	local bad, long = {}, 0
	for _, c in Config.Bots.cast do
		local own = Banter.SAYS[c.name]
		for _, when in { "hunt", "got", "lost", "out", "idle", "gang", "beaten", "fumble" } do
			local lines = own and own[when] or Banter.ANY[when]
			if not own or not lines or #lines == 0 then
				table.insert(bad, c.name .. " " .. when)
			else
				for _, l in lines do
					long = math.max(long, #l)
				end
			end
		end
	end
	check("every one of them has something of their own to say, and it's short", #bad == 0 and long <= 32, table.concat(bad, ", ") .. " " .. long)
	Banter.clear()
	local head = Load.Instance.new("Part")
	check("they say it", Banter.say("Bot Mo", head, "got", 10) and #Banter.peek() == 1)
	check("...and not another word for a moment", not Banter.say("Bot Mo", head, "hunt", 11) and #Banter.peek() == 1)
	Banter.say("Bot Pip", head, "hunt", 11)
	Banter.say("Bot Taz", head, "out", 11.2)
	check("...never more than two at a time, and what's just happened wins", #Banter.peek() == 2 and Banter.peek()[2].name == "Bot Taz" and Banter.peek()[1].name == "Bot Pip")
	check("...and a player says nothing we've made up", not Banter.say("Ava", head, "got", 12))
	head:Destroy()
	Banter.step(12)
	Banter.step(20)
	check("...gone again after a couple of seconds, whoever's left by then", #Banter.peek() == 0)
	Banter.clear()
end

-- Whoever's holding one isn't left in peace with it (Config.First.peace), in any battle but the first.
do
	local Q, Skill = Config.First.peace, Load.module("src/shared/Skill")
	local worst, came, late, held = 0, 0, 0, 0
	for s = 1, 12 do
		Room.use(Room.ORDER[s % #Room.ORDER + 1])
		local level = ({ 0.1, 0.5, 0.9 })[s % 3 + 1]
		local after, alone = Skill.blend(Q.after, level), 0
		local time_ = math.huge
		Arena.round({ seed = s, levels = { 0, 0, 0, 0, 0, 0, 0 }, people = 1, objects = 4, first = 2 + s * 3, level = level, drive = Person.new("f1", 0.6, s).drive, onEvent = function(e)
			if e.target == "f1" and (e.kind == "hurt" or e.kind == "safe") then
				alone = 0
			elseif e.kind == "hunt" and e.target == "f1" and e.power ~= "idle" then
				came += 1
				late += if time_ <= Q.stop then 1 else 0
			end
		end, watch = function(m, bodies, now)
			time_ = if m.contest.open then time_ else math.huge
			local me = m.contest.fighters.f1
			local free, after_ = false, false
			for id, brain in m.brains do
				local them = m.contest.fighters[id]
				free = free or (brain.sent == nil and not them.holding and not them.outUntil)
				after_ = after_ or brain.sent == "f1"
			end
			alone = if me.holding and free and not after_ then alone + 0.05 else 0
			held += if me.holding then 0.05 else 0
			worst = math.max(worst, alone - after)
		end })
	end
	print(string.format("  holding one: %.0f s in 12 battles, and somebody came for it %d times", held, came))
	check("nobody holds one in peace for long: somebody comes", came >= 12 and worst < 5, came .. " " .. worst)
end

Load.done()
