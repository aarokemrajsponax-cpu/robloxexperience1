-- A stand-in for somebody at the keyboard, to see how a round goes for them against the computer
-- players. `skill`: 0.2 a child in their first round, 0.5 has played a few, 0.85 good at it, 1 as good as
-- anybody gets. They act on
-- what they saw a moment ago, dawdle, press buttons late, swing out of reach and face the wrong way:
-- less and less as they get better. It plays only through the buttons a real player has.
local Load = require("./load")
local Vector3 = Load.Vector3
local Closing = Load.module("src/shared/Closing")
local Config = Load.module("src/shared/Config")
local Nav = Load.module("src/shared/Nav")
local Room = Load.module("src/shared/Room")

local Person = {}

local function flat(a, b)
	return Vector3.new(b.X - a.X, 0, b.Z - a.Z)
end

-- What plays body `id` in Arena.round({ people = 1, drive = Person.new(...).drive }).
-- `style`: a way of playing, for when it's not just anybody (tests/versus.luau).
--   away      put the phone down
--   runner    never hits anybody: takes one off the floor and runs
--   brawler   only goes for cocoons somebody's holding
--   vulture   hangs about till the last 25 seconds, and then goes for whoever's losing theirs
--   camper    takes the nearest one and stands still with it
--   masher    presses the hit button all the time, whatever's in front of them
--   griefer   follows `mark` round and hits them, and doesn't care about cocoons
--   friend    leaves `mark`'s cocoon alone, and goes for whoever's hitting them
function Person.new(id, skill, seed, style, mark)
	local r = Load.Random.new(seed * 131 + 7)
	local miss = 1 - skill
	local p = {
		planAt = 0, target = nil, path = nil, k = 1, idleTo = 0, swingAt = 0, grabAt = nil, fleeTo = nil, boostAt = 0,
		swings = 0, crowd = 0, crowdMost = 0, heldFor = 0, near3 = 0, started = nil, ganged = 0, held = 0,
	}
	local left_ = math.huge
	local function go(body, to)
		-- (They can see the wall coming, and get in out of the wind: the better they are, the sooner.)
		if Closing.outside(body.feet(), left_ - 2 * skill) > 4 * miss - 3 then
			to = Closing.inside(body.feet(), left_ - 2, 9)
			to = Nav.safe(to.X, to.Z)
		elseif to then
			to = Closing.inside(to, left_ - 1, 4)
		end
		if not to then
			p.path = nil
			body.walk(nil, nil)
			return
		end
		if not p.path or (p.to - to).Magnitude > 4 then
			p.path, p.to, p.k = Nav.path(body.feet(), to), to, 1
		end
		while p.k < #p.path and flat(body.feet(), p.path[p.k]).Magnitude < 2.4 do
			p.k += 1
		end
		body.walk(p.path[p.k], nil)
	end
	function p.drive(match, bodies, now, left)
		local body = match.bodies[id]
		local me = match.contest.fighters[id]
		local here = body.feet()
		p.started = p.started or now + r:NextNumber(0.4, 1) + miss * r:NextNumber(0, 3.5)
		if me.outUntil or now < p.started or body.flying() then
			-- (Come down somewhere else, they look where they are; not back to the pad for another go.)
			p.path = nil
			body.walk(nil, nil)
			return
		end
		left_ = left
		if style == "away" then
			return
		elseif style == "masher" and now >= p.swingAt and not me.holding then
			p.swingAt = now + 0.2
			match:press(id, "action", now)
		elseif style == "camper" and me.holding then
			body.walk(nil, nil)
			for _, there in match.bodies do
				local d = flat(here, there.feet()).Magnitude
				if d > 0.1 and d < 8 and now - me.shoveAt > Config.Contest.shoveCooldown and r:NextNumber() < 0.02 + 0.12 * skill then
					match:press(id, "action", now)
				end
			end
			return
		elseif style == "griefer" or style == "friend" then
			-- Whoever it is they're after: their mark, or whoever's nearest to their friend.
			local after = if style == "griefer" then mark else nil
			if style == "friend" and not me.holding and match.contest.fighters[mark].holding then
				local near = 14
				for other, there in match.bodies do
					local far = if other ~= id and other ~= mark and not match.contest.fighters[other].outUntil then flat(match.bodies[mark].feet(), there.feet()).Magnitude else math.huge
					if far < near then
						after, near = other, far
					end
				end
			end
			if after then
				local gap = if match.bodies[after] then flat(here, match.bodies[after].feet()) else Vector3.new(0, 0, 99)
				local weapon = Config.Weapons[me.weapon]
				go(body, if gap.Magnitude > 3 then match.bodies[after].feet() else nil)
				if gap.Magnitude < weapon.reach and now >= p.swingAt and not match.contest.fighters[after].outUntil then
					p.swingAt = now + weapon.cooldown + miss * r:NextNumber(0, 0.6)
					local a = math.atan2(gap.X, gap.Z) + r:NextNumber(-1, 1) * miss * 1.5
					body.look = Vector3.new(math.sin(a), 0, math.cos(a))
					match:press(id, "action", now)
				end
				return
			end
		end
		-- The big button: pressed soon after it lights up, or kept a moment for when there's somebody to use it on.
		if me.charge >= 100 then
			p.fullAt = p.fullAt or now + 0.4 + miss * r:NextNumber(0.2, 2.2)
			local worth = now > p.fullAt + 2 + 4 * skill or left < 4
			for other, there in match.bodies do
				local them = match.contest.fighters[other]
				local far = if other ~= id and not them.outUntil then flat(here, there.feet()).Magnitude else math.huge
				worth = worth or (if me.holding then far < 9 else them.holding and far < 20)
			end
			if worth and now >= p.fullAt then
				match:press(id, "unleash", now)
				p.planAt = 0
			end
		else
			p.fullAt = nil
		end
		-- A paw coming down on them: out from under it, if they've seen it in time.
		for _, paw in match.paws do
			local away = flat(paw.at, here)
			if away.Magnitude < paw.reach and r:NextNumber() < 0.04 + 0.3 * skill then
				p.duckTill, p.duckTo = now + 0.5, here + (if away.Magnitude > 0.1 then away.Unit else Vector3.new(1, 0, 0)) * 12
			end
		end
		-- (And out of whatever else is marked on the floor.)
		local out = match:out(id, now, 0.28)
		if out and now >= (p.duckTill or 0) and r:NextNumber() < 0.04 + 0.3 * skill then
			p.duckTill, p.duckTo = now + 0.4, out
		end
		if now < (p.duckTill or 0) then
			local to = Nav.safe(math.clamp(p.duckTo.X, -80, 80), math.clamp(p.duckTo.Z, -80, 80))
			go(body, to)
			return
		end
		-- (How many are after them: for the numbers, not for them.)
		if me.holding then
			local n = 0
			for _, brain in match.brains do
				n += if brain.target == me.holding then 1 else 0
			end
			p.held += 1
			p.crowd += n
			p.crowdMost = math.max(p.crowdMost, n)
			p.ganged += if n >= 3 then 1 else 0
		end
		if now < p.idleTo then
			body.walk(nil, nil)
			return
		end
		if p.wasHolding and not me.holding then
			p.mine, p.mineTill, p.planAt = p.wasHolding, now + 14, 0
		end
		p.wasHolding = me.holding
		if me.holding then
			p.target, p.grabAt = nil, nil
			local near, far = nil, math.huge
			for other, there in match.bodies do
				local them = match.contest.fighters[other]
				local d = if other ~= id and not them.holding and not them.outUntil then flat(here, there.feet()).Magnitude else math.huge
				if d < far then
					near, far = there.feet(), d
				end
			end
			if now >= p.planAt then
				p.planAt = now + 0.5 + miss * r:NextNumber(0.3, 1.4)
				if r:NextNumber() < miss * 0.3 then
					p.idleTo = now + r:NextNumber(0.3, 1.1)
				end
				p.fleeTo = nil
				if near and far < 24 + 20 * skill then
					-- Away, more or less.
					local away = -flat(here, near)
					local a = math.atan2(away.X, away.Z) + r:NextNumber(-1.4, 1.4) * (0.4 + miss)
					local to = Vector3.new(math.clamp(here.X + math.sin(a) * 30, -80, 80), 0, math.clamp(here.Z + math.cos(a) * 30, -80, 80))
					p.fleeTo = Nav.safe(to.X, to.Z)
					-- (The better they are, the more ways out they think of, and they know a corner when they see one.)
					local bestWay = -math.huge
					for try = 0, math.floor(math.max(0, skill - 0.4) * 16) do
						local b = r:NextNumber(0, math.pi * 2)
						local way = if try == 0 then p.fleeTo else Nav.safe(math.clamp(here.X + math.sin(b) * 32, -78, 78), math.clamp(here.Z + math.cos(b) * 32, -78, 78))
						local clear, go_ = math.huge, flat(here, way)
						for other, there in match.bodies do
							local them = match.contest.fighters[other]
							if other ~= id and not them.holding and not them.outUntil then
								local toThem = flat(here, there.feet())
								clear = math.min(clear, flat(way, there.feet()).Magnitude)
								if toThem.Magnitude < 25 and go_.Magnitude > 1 and toThem.Magnitude > 0.1 then
									clear -= math.max(0, toThem.Unit:Dot(go_.Unit)) * (25 - toThem.Magnitude)
								end
							end
						end
						if clear > bestWay then
							bestWay, p.fleeTo = clear, way
						end
					end
				end
			end
			go(body, p.fleeTo)
			if far < 8 and now - me.shoveAt > Config.Contest.shoveCooldown and r:NextNumber() < 0.02 + 0.12 * skill then
				match:press(id, "action", now)
			elseif far < 14 and r:NextNumber() < 0.01 + 0.08 * skill then
				match:press(id, "boost", now)
			end
			for k, name in me.slots do
				if name ~= "" and name ~= "Magnet" and far < 10 and r:NextNumber() < 0.01 + 0.05 * skill then
					match:press(id, "ability" .. k, now)
				end
			end
			return
		end
		p.fleeTo = nil
		if now >= p.planAt or not p.target then
			p.planAt = now + 0.6 + miss * r:NextNumber(0.4, 1.8)
			if r:NextNumber() < miss * 0.22 then
				p.idleTo = now + r:NextNumber(0.4, 1.4)
			end
			-- One on the floor if there is one; else whoever has the nearest.
			local best, bestFar = nil, math.huge
			for object, o in match.contest.objects do
				local far = flat(here, match:objectAt(object)).Magnitude + (if o.state == "held" then 45 else 0) + r:NextNumber(0, 40) * miss
				if o.state == "held" and skill > 0.6 then
					-- (Somebody good goes for whoever's already losing theirs.)
					far -= (1 - o.grip / math.max(1, o.maxGrip)) * 40 * skill
				end
				-- (Somebody's just had it off them, and there's an arrow over him.)
				if p.guided and p.mine == object and o.state == "held" and now < p.mineTill and r:NextNumber() < 0.6 + 0.4 * skill then
					far -= 90
				end
				if style == "brawler" and o.state ~= "held" or style == "runner" and o.state == "held" or style == "vulture" and left > 25 or style == "friend" and o.holder == mark then
					far += 1000
				end
				if far < bestFar then
					best, bestFar = object, far
				end
			end
			if best ~= p.target then
				p.grabAt = nil
			end
			p.target, p.loath = best, bestFar > 900
		end
		if p.loath then
			-- (Nothing they'd want: they wander over that way, and stop short of it.)
			local to = match:objectAt(p.target)
			go(body, if flat(here, to).Magnitude > 22 then to else nil)
			return
		end
		local o = match.contest.objects[p.target]
		local at = match:objectAt(p.target)
		local gap = flat(here, at)
		if o.state ~= "held" then
			go(body, at)
			if match:nearest(id, now) then
				p.grabAt = p.grabAt or now + 0.15 + miss * r:NextNumber(0.1, 0.8)
				if now >= p.grabAt and not me.pending then
					match:press(id, "grab", now)
					p.grabAt = now + 0.4 + miss * 0.8
				end
			end
		else
			p.grabAt = nil
			local weapon = Config.Weapons[me.weapon]
			go(body, if gap.Magnitude > 3 then at else nil)
			if gap.Magnitude > 20 and gap.Magnitude < 45 and r:NextNumber() < 0.01 + 0.04 * skill then
				match:press(id, "boost", now)
			end
			for k, name in me.slots do
				if name ~= "" and gap.Magnitude < 12 and r:NextNumber() < 0.02 + 0.05 * skill then
					match:press(id, "ability" .. k, now)
				end
			end
			if gap.Magnitude < weapon.reach + 5 * miss and now >= p.swingAt then
				p.swingAt = now + weapon.cooldown + miss * r:NextNumber(0, 0.6)
				p.swings += 1
				local off = r:NextNumber(-1, 1) * miss * 1.5
				local a = math.atan2(gap.X, gap.Z) + off
				body.look = Vector3.new(math.sin(a), 0, math.cos(a))
				match:press(id, "action", now)
			end
		end
	end
	return p
end

return Person
