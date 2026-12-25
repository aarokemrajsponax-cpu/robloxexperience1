-- A pretend battle with Vespera, for tests/boss.luau and tests/duel.luau: people with legs, eyes and
-- a reaction time. They chase her, swing when they can reach, and get out of the way of most of what
-- they see coming. A model, not people: good for comparing, not for promising.
local Load = require("./load")
local V = Load.Vector3
local Config = Load.module("src/shared/Config")
local Domain = Load.module("src/shared/Domain")
local Vespera = Load.module("src/shared/Vespera")

local Siege = {}

-- `skill`: 0 to 1, how much of what's coming they notice. Returns what happened.
function Siege.run(o)
	local random = Load.Random.new(o.seed or 1)
	local v = Vespera.new(random, o.level)
	local n, skill = o.n or 1, o.skill or 0.6
	local people, minds = {}, {}
	local weapon = Config.Weapons[o.weapon or "Bat"]
	local hit = 1 + 0.25 * (o.power or 0) / 10
	local run = 16 + 1.6 * (o.speed or 0) / 10
	for k = 1, n do
		local id = "p" .. k
		v:join(id)
		people[id] = { at = Domain.arrive(k, n), out = false, hidden = false }
		minds[id] = { health = 100, hitAt = -9, hurtAt = -9, jump = -9, sees = {}, downs = 0, hurt = 0, by = {} }
	end
	local now, dt = 100, 0.1
	v:begin(now)
	local log = { phases = {}, kinds = {}, struck = 0, bloomsWon = 0, bloomsLost = 0, minds = minds, v = v, events = {} }
	local over = nil
	while over == nil and now < 100 + 1200 do
		now += dt
		v:step(now, dt, people)
		for _, e in v:take() do
			log.events[e.kind] = (log.events[e.kind] or 0) + 1
			if e.kind == "act" then
				log.kinds[e.name] = (log.kinds[e.name] or 0) + 1
			elseif e.kind == "phase" then
				log.phases[e.n] = now - 100
			elseif e.kind == "hurt" then
				local m, p = minds[e.who], people[e.who]
				if not p.out then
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
			elseif e.kind == "nectar" then
				minds[e.who].health = math.min(100, minds[e.who].health + e.amount)
			elseif e.kind == "bloomsDone" then
				if e.ok then log.bloomsWon += 1 else log.bloomsLost += 1 end
			elseif e.kind == "collapse" then
				for _, p in people do
					p.at = Domain.within(p.at, Domain.INNER - 4)
				end
			elseif e.kind == "over" then
				over = e.ok
			end
		end
		for id, p in people do
			local m = minds[id]
			if not p.out then
				if now - m.hurtAt > 4 then
					m.health = math.min(100, m.health + 14 * Config.Vespera.regen * dt)
				end
				-- What they've noticed that's about to land on them.
				local away = nil
				for hid, h in v.hazards do
					if m.sees[hid] == nil then
						m.sees[hid] = if random:NextNumber() < skill then h.from + random:NextNumber(0.25, 0.6) else math.huge
					end
					if now >= m.sees[hid] then
						if h.shape == "ring" then
							local reach = (now + 0.15 - h.lands) * h.speed
							local far = (p.at - h.at).Magnitude
							if reach > far - 3 and reach < far + 1 and now - m.jump > 0.7 then m.jump = now end
						elseif h.kind == "Mark" and n > 1 then
							if (p.at - h.at).Magnitude > 5 then away = h.at - p.at end
						elseif now < h.ends and Vespera.inside(h, p.at, math.max(now, h.lands)) then
							if h.shape == "line" and h.turn then
								if now > h.lands - 0.1 and now - m.jump > 0.7 then m.jump = now end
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
					for _, b in v.blooms do
						if not b.lit then
							-- (They share them out, more or less.)
							local far = (p.at - b.at).Magnitude + (if (b.k + tonumber(string.sub(id, 2))) % 2 == 0 then 0 else 18)
							if far < best then bloom, best = b, far end
						end
					end
					local mate = nil
					for other, q in people do
						if q.out and other ~= id and (q.at - p.at).Magnitude < 30 then mate = q end
					end
					if bloom then to = bloom.at
					elseif mate and skill > 0.3 then to = mate.at
					elseif next(v.moths) and (p.at - v.at).Magnitude > 15 then
						for _, mo in v.moths do to = mo.at end
					elseif m.health < 45 and next(v.drops) then
						for _, d in v.drops do to = d.at end
					else to = v.at - (v.at - p.at).Unit * 6 end
				end
				local g = V.new(to.X - p.at.X, 0, to.Z - p.at.Z)
				local step = math.min(g.Magnitude, run * dt)
				local at = if g.Magnitude > 0.05 then p.at + g.Unit * step else p.at
				at = Domain.within(V.new(at.X, 0, at.Z), v.reach - 1)
				local air = now - m.jump
				p.at = V.new(at.X, if air < 0.54 then 7.2 * (1 - ((air - 0.27) / 0.27) ^ 2) else 0, at.Z)
				-- (Nobody swings the very moment they can.)
				if now - m.hitAt >= weapon.cooldown + 0.12 then
					local flat = V.new(v.at.X - p.at.X, 0, v.at.Z - p.at.Z).Magnitude
					local pest = nil
					for mid, mo in v.moths do
						if (mo.at - V.new(p.at.X, mo.at.Y, p.at.Z)).Magnitude <= 6 and random:NextNumber() < skill then pest = mid end
					end
					if pest then
						m.hitAt = now
						v:swat(id, pest, weapon.damage * hit, now)
					elseif flat <= weapon.reach + 4 and v.up < 5 and v.state ~= "enter" then
						m.hitAt = now
						if v:strike(id, weapon.damage * hit, now) == "hit" then log.struck += 1 end
					else
						for mid, mo in v.moths do
							if (mo.at - V.new(p.at.X, mo.at.Y, p.at.Z)).Magnitude <= weapon.reach then
								m.hitAt = now
								v:swat(id, mid, weapon.damage * hit, now)
								break
							end
						end
					end
				end
			end
		end
	end
	log.won, log.time = over == true, now - 100
	return log
end

return Siege
