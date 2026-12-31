-- Plays rounds of the real match with simulated bodies: they walk at their pace, climb what the
-- room lets them climb and can't pass through walls.
local Load = require("./load")
local roblox = require("@lune/roblox")
local Vector3 = roblox.Vector3
local Config = Load.module("src/shared/Config")
local Room = Load.module("src/shared/Room")
local Nav = Load.module("src/shared/Nav")
local Stats = Load.module("src/shared/Stats")
local Match = Load.module("src/server/Match")
local Surprises = Load.module("src/server/Surprises")

local Arena = {}

function Arena.body(id, bot, at)
	local b = { id = id, name = id, bot = bot, at = at, look = Vector3.new(0, 0, -1), speed = 16, to = nil, stuck = 0, moved = 0 }
	function b.feet()
		return b.at
	end
	function b.facing()
		return b.look
	end
	function b.walk(to, face)
		b.to = to
		b.face = face
	end
	function b.pace(speed)
		b.speed = speed
	end
	-- (Off a pad: out of reach of the floor until they land.)
	function b.fling(_, to, time)
		b.landAt, b.landTo = time or Config.Arena.padFlight, to
		b.flights = (b.flights or 0) + 1
	end
	function b.flying()
		return b.landAt ~= nil
	end
	function b.place(at, look)
		b.at, b.look, b.landAt = at, look.Unit, nil
	end
	function b.still(on)
		b.held = on
	end
	local function slide(dx, dz)
		local function try(x, z)
			local h, shut = Room.ground(x, z)
			if not shut and h - b.at.Y <= 1.9 then
				b.at = Vector3.new(x, h, z)
				return true
			end
			return false
		end
		return try(b.at.X + dx, b.at.Z + dz) or try(b.at.X + dx, b.at.Z) or try(b.at.X, b.at.Z + dz)
	end
	function b.push(dir, far)
		for _ = 1, 8 do
			slide(dir.X * far / 8, dir.Z * far / 8)
		end
	end
	function b.step(dt)
		if b.landAt then
			b.landAt -= dt
			if b.landAt <= 0 then
				b.at, b.landAt = b.landTo, nil
			end
			return
		elseif b.held then
			return
		end
		local to = b.to
		if to then
			local gap = Vector3.new(to.X - b.at.X, 0, to.Z - b.at.Z)
			if gap.Magnitude > 0.2 then
				b.look = gap.Unit
				local far = math.min(b.speed * dt, gap.Magnitude)
				local was = b.at
				slide(gap.Unit.X * far, gap.Unit.Z * far)
				b.moved += (b.at - was).Magnitude
				if (b.at - was).Magnitude < far * 0.2 then
					b.stuck += dt
				end
			end
		end
		if b.face then
			local gap = Vector3.new(b.face.X - b.at.X, 0, b.face.Z - b.at.Z)
			if gap.Magnitude > 0.5 then
				b.look = gap.Unit
			end
		end
	end
	return b
end

-- Plays a round. opts: seed, levels (one per fighter), players (how many are "people", driven by
-- opts.drive), events (called with each), surprise (one of Config.Surprises, half way through).
function Arena.round(opts)
	local random = Load.Random.new(opts.seed * 7919 + 13)
	local levels = opts.levels
	local n = #levels
	local surprise = nil
	local match = Match.new(random, function(e)
		if opts.onEvent then
			opts.onEvent(e)
		end
		if surprise then
			surprise:heard(e)
		end
	end)
	local bodies = {}
	-- (Who the computer players are: as in the game, the thief and some of the others.)
	local cast, others = {}, {}
	for k, c in Config.Bots.cast do
		table.insert(if c.way == "thief" then cast else others, k)
	end
	while #others > 0 do
		table.insert(cast, table.remove(others, random:NextInteger(1, #others)))
	end
	for k = 1, n do
		local who = cast[(k - 1 - (opts.people or 0)) % #cast + 1]
		local always = if opts.people and k > opts.people then Config.Bots.cast[who].weapon else nil
		local at = Room.Arrivals[(k + opts.seed) % #Room.Arrivals + 1]
		local b = Arena.body("f" .. k, not (opts.people and k <= opts.people), at)
		bodies[k] = b
		match:addFighter(b, Stats.level(levels[k]), who, always or if opts.weapons then opts.weapons[k] else nil, if opts.slots then opts.slots[k] else nil, if type(opts.level) == "table" then opts.level[k] else opts.level)
		if opts.fresh and k == 1 then
			match.contest.fighters.f1.fresh = true
			match.contest.fighters.f1.comeback = opts.comeback
		end
		if opts.ease and k == 1 then
			match.contest.fighters.f1.ease = opts.ease
		end
		if opts.first and k == 1 then
			match:first("f1", opts.first, opts.level)
		end
	end
	local spots = table.clone(Room.Spots)
	for id = 1, opts.objects or math.floor(n * Config.Round.cocoonsPerFighter + 0.5) do
		local k = random:NextInteger(1, #spots)
		match:addThing({ id = id, rarity = if id == 1 then "Rare" else "Common", at = table.remove(spots, k) })
	end
	-- (opts.waits: the first fighter stands about until this many seconds are left.)
	local patience = if opts.waits then match.brains.f1 else nil
	if patience then
		match.brains.f1 = nil
	end
	local dt, now, T = 0.05, 100, Config.Round.fightTime
	match:open()
	local worst = 0
	for tick = 1, T / dt do
		now += dt
		for _, b in bodies do
			b.step(dt)
		end
		if tick % 2 == 0 then
			if opts.surprise and not surprise and T - tick * dt <= Config.Surprise.at then
				surprise = Surprises.new(opts.surprise, match, opts.seed, now + Config.Surprise.warn, random)
			elseif surprise and not surprise.done then
				surprise:step(now)
			end
			local from = os.clock()
			match:step(now, dt * 2, T - tick * dt)
			worst = math.max(worst, os.clock() - from)
			if patience and T - tick * dt <= opts.waits then
				match.brains.f1, patience = patience, nil
			end
			if opts.drive then
				opts.drive(match, bodies, now, T - tick * dt)
			end
		end
		if opts.watch then
			opts.watch(match, bodies, now)
		end
	end
	local won = match:finish()
	if surprise then
		match.paid, match.told = surprise:finish(won)
	end
	return won, match, bodies, worst
end

return Arena
