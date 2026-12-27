-- A pretend battle with Vespera, for tests/boss.luau and tests/duel.luau: people with legs, eyes and
-- a reaction time. They chase her, swing when they can reach, and get out of the way of most of what
-- they see coming. A model, not people: good for comparing, not for promising.
local Load = require("./load")
local V = Load.Vector3
local Config = Load.module("src/shared/Config")
local Domain = Load.module("src/shared/Domain")
local Stats = Load.module("src/shared/Stats")
local Vespera = Load.module("src/shared/Vespera")

local Siege = {}

-- What sort of player. `sees`: how much of what's coming they notice, and `react`, how soon. `aim`: how many of
-- their swings meet her. `idle`: how long they dawdle between two. `shy`: the health at which they back off for a
-- while. `jumps`: how many jumps are in time. `learns`: how long they look at the first moonblooms before they
-- know what they're for. `answers`: how many lights they meet. `level`: how trained they are.
Siege.PLAYERS = {
	young = { sees = 0.4, react = { 0.5, 1.1 }, aim = 0.65, idle = 0.45, shy = 30, jumps = 0.3, learns = 9, answers = 0.25, level = 2 },
	first = { sees = 0.55, react = { 0.4, 0.95 }, aim = 0.75, idle = 0.3, shy = 40, jumps = 0.5, learns = 6, answers = 0.4, level = 4 },
	again = { sees = 0.7, react = { 0.3, 0.75 }, aim = 0.85, idle = 0.2, shy = 38, jumps = 0.65, learns = 2.5, answers = 0.6, level = 6 },
	good = { sees = 0.88, react = { 0.22, 0.5 }, aim = 0.95, idle = 0.1, shy = 30, jumps = 0.85, learns = 1, answers = 0.85, level = 20 },
}
-- (The plain one the other tests ask for, by `skill`: it knows everything, and only misses things.)
local function plain(skill)
	return { sees = skill, react = { 0.25, 0.6 }, aim = 1, idle = 0.12, shy = 0, jumps = 1, learns = 0, answers = skill, level = 3 }
end

-- `who`: names from PLAYERS, one for each person; or `n` people with a `skill` from 0 to 1. `lost`: how many
-- times they've lost before. Returns what happened.
function Siege.run(o)
	local random = Load.Random.new(o.seed or 1)
	local v = Vespera.new(random, o.level, o.lost)
	local n = if o.who then #o.who else o.n or 1
	local people, minds = {}, {}
	local weapon = Config.Weapons[o.weapon or "Bat"]
	for k = 1, n do
		local id = "p" .. k
		v:join(id)
		local sort = if o.who then Siege.PLAYERS[o.who[k]] else plain(o.skill or 0.6)
		people[id] = { at = Domain.arrive(k, n), out = false, hidden = false }
		minds[id] = { sort = sort, stats = Stats.of(Stats.level(sort.level)), health = 100, hitAt = -9, hurtAt = -9, jump = -9, sees = {}, plan = {}, learnt = 0, away = false, downs = 0, hurt = 0, answers = 0, by = {} }
	end
	local now, dt = 100, 0.1
	v:begin(now)
	local log = { phases = {}, kinds = {}, struck = 0, bloomsWon = 0, bloomsLost = 0, minds = minds, v = v, events = {} }
	local over, bloomed = nil, nil
	while over == nil and now < 100 + 1200 do
		now += dt
		v:step(now, dt, people)
		for _, e in v:take() do
			log.events[e.kind] = (log.events[e.kind] or 0) + 1
			if o.hear then
				o.hear(e, now - 100, v, people, minds)
			end
			if e.kind == "act" then
				log.kinds[e.name] = (log.kinds[e.name] or 0) + 1
			elseif e.kind == "phase" then
				log.phases[e.n] = now - 100
			elseif e.kind == "hurt" then
				local m, p = minds[e.who], people[e.who]
				if not p.out and now >= (m.safe or 0) then
					m.health -= e.amount
					m.hurt += e.amount
					m.by[e.name] = (m.by[e.name] or 0) + 1
					m.hurtAt = now
					if m.health <= 0 then
						p.out = true
						m.downs += 1
						p.at = V.new(p.at.X, 0, p.at.Z)
					end
				end
			elseif e.kind == "up" then
				people[e.who].out = false
				minds[e.who].health = 100 * e.amount
				minds[e.who].safe = now + 1.2 -- (their bubble, until they swing)
			elseif e.kind == "nectar" then
				minds[e.who].health = math.min(100, minds[e.who].health + e.amount)
			elseif e.kind == "blooms" then
				bloomed = now
			elseif e.kind == "bloomsDone" then
				if e.ok then log.bloomsWon += 1 else log.bloomsLost += 1 end
				for _, m in minds do
					m.learnt += 1
				end
			elseif e.kind == "collapse" then
				for _, p in people do
					p.at = Domain.within(p.at, Domain.INNER - 4)
				end
			elseif e.kind == "answered" then
				minds[e.who].answers += 1
			elseif e.kind == "over" then
				over = e.ok
			end
		end
		for id, p in people do
			local m = minds[id]
			local sort = m.sort
			if not p.out then
				if now - m.hurtAt > Config.Health.regenWait then
					m.health = math.min(100, m.health + Config.Health.regen * Config.Vespera.regen * dt)
				end
				m.away = m.health < sort.shy or (m.away and m.health < sort.shy + 25)
				-- What they've noticed that's about to land on them.
				local away, hold, meet = nil, false, false
				for hid, h in v.hazards do
					if m.sees[hid] == nil then
						m.sees[hid] = if random:NextNumber() < sort.sees then h.from + random:NextNumber(sort.react[1], sort.react[2]) else math.huge
					end
					if h.answers then
						-- (A light: some wait for it, and some go on swinging as if it weren't there.)
						if h.who == id then
							if m.plan[hid] == nil then
								m.plan[hid] = if random:NextNumber() < sort.answers then h.lands + random:NextNumber(-0.34, 0.2) else false
							end
							local plan = m.plan[hid]
							if plan then
								hold = h.lands - now < 1.2
								meet = now >= plan
							end
						end
					elseif now >= m.sees[hid] then
						if h.shape == "ring" then
							local reach = (now + 0.15 - h.lands) * h.speed
							local far = (p.at - h.at).Magnitude
							if reach > far - 3 and reach < far + 1 and now - m.jump > 0.7 and m.sees["jump" .. hid] == nil then
								m.sees["jump" .. hid] = true
								if random:NextNumber() < sort.jumps then m.jump = now end
							end
						elseif h.kind == "Mark" and n > 1 then
							if (p.at - h.at).Magnitude > 5 then away = h.at - p.at end
						elseif now < h.ends and h.damage > 0 and Vespera.inside(h, p.at, math.max(now, h.lands)) then
							if h.shape == "line" and h.turn then
								if now > h.lands - 0.1 and now - m.jump > 0.7 and random:NextNumber() < sort.jumps then m.jump = now end
							elseif h.shape == "line" then
								away = V.new(-h.look.Z, 0, h.look.X)
								if away:Dot(p.at - h.at) < 0 then away = -away end
							elseif h.shape == "circle" then
								away = p.at - h.at
							elseif h.shape == "edge" then
								away = -p.at
							else
								away = Vespera.spin(h.look, math.rad(120))
							end
							if away and away.Magnitude < 0.1 then away = V.new(1, 0, 0) end
						end
					end
				end
				local to = nil
				if away then
					to = p.at + away.Unit * 20
				else
					local bloom, best = nil, math.huge
					if bloomed and now - bloomed >= sort.learns / (1 + m.learnt * 2) then
						for _, b in v.blooms do
							if not b.lit then
								-- (They share them out, more or less.)
								local far = (p.at - b.at).Magnitude + (if (b.k + tonumber(string.sub(id, 2))) % 2 == 0 then 0 else 18)
								if far < best then bloom, best = b, far end
							end
						end
					end
					local mate = nil
					for other, q in people do
						if q.out and other ~= id and (q.at - p.at).Magnitude < 30 then mate = q end
					end
					if bloom then to = bloom.at
					elseif mate and sort.sees > 0.3 then to = mate.at
					elseif m.away and v.openTo <= now then
						-- (Nectar, if there's any; if not, out of her way.)
						to = p.at + (p.at - v.at).Unit * (if (p.at - v.at).Magnitude < 30 then 10 else 0)
						for _, d in v.drops do to = d.at end
					elseif next(v.moths) and (p.at - v.at).Magnitude > 15 then
						for _, mo in v.moths do to = mo.at end
					elseif m.health < 45 and next(v.drops) then
						for _, d in v.drops do to = d.at end
					else to = v.at - (v.at - p.at).Unit * 6 end
				end
				local g = V.new(to.X - p.at.X, 0, to.Z - p.at.Z)
				local step = math.min(g.Magnitude, m.stats.run * dt)
				local at = if g.Magnitude > 0.05 then p.at + g.Unit * step else p.at
				at = Domain.within(V.new(at.X, 0, at.Z), v.reach - 1)
				local air = now - m.jump
				p.at = V.new(at.X, if air < 0.54 then 7.2 * (1 - ((air - 0.27) / 0.27) ^ 2) else 0, at.Z)
				-- (Nobody swings the very moment they can.)
				if now - m.hitAt >= weapon.cooldown + sort.idle and (meet or not hold) then
					local flat = V.new(v.at.X - p.at.X, 0, v.at.Z - p.at.Z).Magnitude
					local pest = nil
					for mid, mo in v.moths do
						local far = (mo.at - V.new(p.at.X, mo.at.Y, p.at.Z)).Magnitude
						if far <= 6 and random:NextNumber() < sort.sees or far <= weapon.reach and flat > weapon.reach + 4 then pest = mid end
					end
					local close = flat <= weapon.reach + 4 and v.up < 5 and v.state ~= "enter"
					if meet or pest or close then
						m.hitAt, m.safe = now, 0
						if v.answer then
							v:answer(id, now)
						end
						if random:NextNumber() < sort.aim then
							if pest then
								v:swat(id, pest, weapon.damage * m.stats.hit, now)
							elseif close and v:strike(id, weapon.damage * m.stats.hit, now) == "hit" then
								log.struck += 1
							end
						end
					end
				end
			end
		end
	end
	log.won, log.time = over == true, now - 100
	log.left = v.health / math.max(1, v.most)
	return log
end

return Siege
