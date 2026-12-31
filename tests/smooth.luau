-- Where a player's screen would stutter: the real client played through everything somebody sees in their first
-- hour, with every frame of its scripts timed, and what ran in the worst of them.
--   lune run tests/smooth.luau             each part of the game: the average frame, the worst, how many were long
--   lune run tests/smooth.luau deep        ...and what was running in the worst frames, piece by piece
--   lune run tests/smooth.luau deep hatch  ...only that part's
-- (Any of them with "touch": as on a phone.) A computer that's busy with something else makes everything look slow,
-- so times are given as they'd be on a quiet one: held up against the same sum, done over and over as it goes. What
-- the checks at the end go by is mostly what can't change from one run to the next: how many things are made at once.
local process = require("@lune/process")
local args = {}
for _, a in process.args do
	args[a] = true
end
local deep = args.deep == true
local only = nil
for a in args do
	only = if a ~= "deep" and a ~= "touch" then a else only
end

local Load = require("./load")
local Vector3 = Load.Vector3
Load.touch = args.touch == true
local check = Load.check

---------------------------------------------------------------------------------------------------
-- The stopwatch: what's running, inside what, and how long each took
---------------------------------------------------------------------------------------------------
local clock = os.clock
-- One thing that ran: how long, how much of that wasn't this screen's (the server's answer, which in here comes back
-- inside the question), how many things it made, and what it called.
local function fresh(name)
	return { name = name, took = 0, away = 0, made = 0, times = 0, kids = {}, order = {} }
end
local root = fresh("frame")
local at = root
local timing = true
-- (Whoever does a bit at a time goes by the clock, so while one of this screen's scripts is running it runs too:
-- as fast as it would on a quiet machine.)
local frameFrom, slowly = nil, 1
function Load.passing()
	return if frameFrom and not Load.server then (clock() - frameFrom) / slowly else 0
end
local function timed(name, fn, server)
	return function(...)
		if not timing then
			return fn(...)
		end
		local up = at
		local node = up.kids[name]
		if not node then
			node = fresh(name)
			up.kids[name] = node
			table.insert(up.order, node)
		end
		at = node
		local top = frameFrom == nil
		local away, made, from = node.away, node.made, clock()
		frameFrom = frameFrom or from
		local out = table.pack(pcall(fn, ...))
		local took = clock() - from
		at = up
		if top then
			frameFrom = nil
		end
		node.took += took
		node.times += 1
		if server then
			node.away = node.took
			node.made = made
			up.away += took
		else
			up.away += node.away - away
			up.made += node.made - made
		end
		if not out[1] then
			error(out[2], 0)
		end
		return table.unpack(out, 2, out.n)
	end
end
Load.timed = timed
local function from(fn)
	local source, line = debug.info(fn, "sl")
	source = string.gsub(source, '^%[string "(.*)"%]$', "%1")
	return string.gsub(string.gsub(source, "^src/", ""), "%.luau$", "") .. ":" .. line, string.find(source, "src/server", 1, true) ~= nil, string.find(source, "src/", 1, true) ~= nil
end

-- Everything the scripts can be called by: signals, and what's put off till later.
local signal = Load.signal
local function listen(s)
	local connect = s.Connect
	s.Connect = function(self, fn)
		local name, server, ours = from(fn)
		return connect(self, if ours then timed("on " .. name, fn, server) else fn)
	end
	return s
end
function Load.signal()
	return listen(signal())
end
for _, s in { Load.heartbeat, Load.stepped, Load.rendered, Load.joined, Load.left } do
	listen(s)
end
local catchUp = Load.catchUp
local marked = setmetatable({}, { __mode = "k" })
function Load.catchUp()
	for _, job in Load.later do
		if not marked[job] then
			marked[job] = true
			local name, server, ours = from(job.fn)
			job.fn = if ours then timed("later " .. name, job.fn, server) else job.fn
		end
	end
	catchUp()
end
-- What's made. (Anything the server makes goes under its own name: see `timed`.)
local new = Load.scripted.new
Load.scripted.new = function(...)
	at.made += 1
	return new(...)
end
-- And, to see inside: everything any of the scripts has for the others to call.
do
	local module, done = Load.module, {}
	local starting = timed("the client starting", function(target)
		local was = Load.reading
		local m = module(target)
		at.away += Load.reading - was
		return m
	end)
	function Load.module(target)
		if target == "src/client/Main" then
			at.made = 0 -- (what was made before it is the server's)
			return starting(target)
		end
		local m = module(target)
		if deep and type(m) == "table" and not done[m] then
			done[m] = true
			local name = if type(target) == "string" then string.match(target, "[^/]+$") else target.Name
			for k, fn in m do
				if type(fn) == "function" and type(k) == "string" and not table.isfrozen(m) then
					local _, server, ours = from(fn)
					local heard = timed(name .. "." .. k, fn, server)
					-- (Not what the tests themselves ask: tests/draw.luau measures words with it.)
					m[k] = if ours then function(...)
						if at == root then
							return fn(...)
						end
						return heard(...)
					end else fn
				end
			end
		end
		return m
	end
end

-- The same work every time, of the sort these scripts do: about half a thousandth of a second on a quiet machine.
local shed = Load.Instance.new("Folder")
local function sum()
	local start, n = clock(), 0
	for k = 1, 30000 do
		n += math.sqrt(k) % 3
	end
	for k = 1, 24 do
		local p = Load.Instance.new("Part")
		p.Name, p.Size, p.CFrame = "P", Vector3.new(1, k, 1), Load.CFrame.new(k, 0, 0) * Load.CFrame.Angles(0, k, 0)
		p.Parent = shed
	end
	for _, p in shed:GetDescendants() do
		n += p.CFrame.Position.X + p.Size.Y
	end
	shed:ClearAllChildren()
	return clock() - start, n
end
local QUIET = 0.0005 -- what it takes on the machine the numbers in the README are from
local pace = {}
local function busy()
	local list = table.clone(pace)
	table.sort(list)
	return list[math.max(1, math.ceil(#list / 2))] / QUIET
end

---------------------------------------------------------------------------------------------------
-- The parts of the game, frame by frame
---------------------------------------------------------------------------------------------------
local parts, part = {}, nil
local function begin(name)
	part = { name = name, frames = {}, ticks = 0, tick = 0, tock = 0, said = 0, bytes = 0, most = 0, what = "", wrote = {} }
	table.insert(parts, part)
	root, at = fresh("frame"), nil
	at = root
	table.clear(pace)
	for _ = 1, 5 do
		table.insert(pace, (sum()))
	end
end
local function finish()
	local slow = busy()
	part.slow = slow
	local all, long, worst, made = 0, 0, 0, 0
	for _, f in part.frames do
		f.ms = (f.took - f.away) * 1000 / slow
		all += f.ms
		long += if f.ms > 33 then 1 else 0
		worst, made = math.max(worst, f.ms), math.max(made, f.made)
	end
	part.average, part.worst, part.long, part.made = all / math.max(1, #part.frames), worst, long, made
end
local function frameOver()
	if part then
		for _, n in root.order do
			root.took += n.took
		end
		root.n = #part.frames + 1
		table.insert(part.frames, root)
		if #part.frames % 10 == 1 then
			table.insert(pace, (sum()))
			slowly = math.max(1, busy())
		end
	end
	root = fresh("frame")
	at = root
end

-- The server's side of it: how long each of its ticks is, and what it says to everybody. How big a message is, near
-- enough; and what's written on things (attributes), which is sent to every screen each time it changes.
local function size(v)
	if type(v) == "table" then
		local n = 2
		for k, x in v do
			n += size(k) + size(x)
		end
		return n
	end
	return if type(v) == "string" then #v + 2 elseif type(v) == "number" then 9 elseif type(v) == "boolean" then 2 elseif v == nil then 1 else 13
end
local written = {}
local function changes(inst)
	local was = written[Load.mark(inst)] or {}
	for name, v in inst:GetAttributes() do
		if was[name] ~= v and name ~= "TestMark" then
			part.wrote[name] = (part.wrote[name] or 0) + 1
		end
		was[name] = v
	end
	written[Load.mark(inst)] = was
end
local heart = Load.heartbeat.Fire
Load.heartbeat.Fire = function(...)
	local had, start = #Load.sent, clock()
	local out = table.pack(pcall(heart, ...))
	if part then
		local took = (clock() - start) * 1000
		part.ticks += 1
		part.tick += took
		part.tock = math.max(part.tock, took)
		for k = had + 1, #Load.sent do
			local big = size(Load.sent[k].args)
			part.said += 1
			part.bytes += big
			if big > part.most then
				part.most, part.what = big, Load.sent[k].name
			end
		end
		local round = Load.dm:GetService("ReplicatedStorage"):FindFirstChild("Round")
		for _, list in { round and { round } or {}, Load.dm:GetService("Workspace").ComputerPlayers:GetChildren(), Load.dm:GetService("Workspace").Cocoons:GetChildren() } do
			for _, inst in list do
				changes(inst)
			end
		end
	end
	if not out[1] then
		error(out[2], 0)
	end
end

local Play
do
	begin("joining")
	-- (Their client starting is all one frame here.)
	Play = require("./play")
	frameOver()
end
local fire = Load.stepped.Fire
Load.stepped.Fire = function(...)
	fire(...)
	frameOver()
end
local tick, find, press, use, save, stand, key = Play.tick, Play.find, Play.press, Play.use, Play.save, Play.stand, Play.key
local ava = Play.ava
local Workspace = Load.dm:GetService("Workspace")
local Storage = Load.dm:GetService("ReplicatedStorage")
local Plot, Config, Bases = Load.module("src/shared/Plot"), Load.module("src/shared/Config"), Load.module("src/server/Services/Bases")
local Round, Panel = Load.module("src/server/Services/RoundService"), Load.module("src/client/UI/Panel")
local Handset, Home = Load.module("src/client/Phone/Handset"), Load.module("src/client/Controllers/Home")
local function next_(name)
	finish()
	begin(name)
end
-- (What isn't the game: things given out of the blue, for the sake of what comes next.)
local function given(fn)
	timing = false
	Load.server = true
	fn()
	Load.server = false
	timing = true
end

tick(4)
next_("the raccoon")
do
	local Bandit = Load.module("src/client/Controllers/Bandit")
	for _ = 1, 160 do
		tick(0.05)
		if find("Home/Use").Visible and find("Home/Use/Face/Title").Text == "STEAL IT BACK!" then
			break
		end
		if Bandit.spot and Bandit.spot() then
			ava.Character:PivotTo(Load.CFrame.new(Bandit.spot() + Vector3.new(0, 0, 2)))
		end
	end
	use()
	tick(6)
end

-- A battle, played well enough to see everything in it: up in the lift, a cocoon picked up, lost, blows both ways.
local function battle(seconds)
	press("Home/Play")
	tick(2.5)
	check("a round starts", Play.untilPhase("Look", 25))
	check("...and the fight", Play.untilPhase("Fight", 15))
	local match = Round.peek().match
	local me = match.contest.fighters.p501
	for n = 1, seconds * 20 do
		if Play.phase() ~= "Fight" then
			break
		end
		local feet = match.bodies.p501.feet()
		local to, far = nil, math.huge
		for id, o in match.contest.objects do
			local d = (match:objectAt(id) - feet).Magnitude
			if o.state ~= "held" and d < far then
				to, far = match:objectAt(id), d
			end
		end
		local foe, near = nil, math.huge
		for id, b in match.bodies do
			local d = if id == "p501" then math.huge else (b.feet() - feet).Magnitude
			if d < near then
				foe, near = b.feet(), d
			end
		end
		me.health = math.max(me.health, 40)
		local go = if me.holding then nil elseif n % 200 < 120 and to then to else foe
		tick(0.05, function()
			if go then
				Play.walkTo(go, 16)
			end
		end)
		if not me.holding and to and far < 7 and n % 200 < 120 then
			key("E")
		elseif near < 8 and n % 11 == 0 then
			key("F")
		end
		if n % 170 == 0 then
			key("Q")
		elseif n % 230 == 0 then
			key("One")
		elseif n % 310 == 0 then
			key("Two")
		end
	end
end
next_("the first battle")
battle(100)
next_("results")
check("it ends", Play.untilPhase("Results", 100))
tick(8)
next_("coming home")
do
	press("Fight/Leave")
	tick(0.3)
	if Play.phase() ~= "Idle" and ava:GetAttribute("Place") == "arena" then
		press("Fight/Leave")
	end
	tick(6)
	check("home again", ava:GetAttribute("Place") == "home")
end

-- Somebody with things to look at: pets, money, and one of each finish of cocoon to open.
given(function()
	local s = save()
	s.step, s.money, s.won, s.opened, s.rides, s.reached = 0, 5e6, 6, 6, 8, 9
	s.pets = { { uid = 901, id = "lion", level = 3 }, { uid = 902, id = "lamb", level = 1 }, { uid = 903, id = "swan", level = 2, finish = "Gold" }, { uid = 904, id = "dragon", level = 4 }, { uid = 905, id = "whale", level = 2, finish = "Starlit" } }
	s.nextPet, s.seen = 906, 5000
	s.orin.snatched, s.orin.toured, s.orin.met = true, true, true
	s.hatching = {
		{ nest = 1, rarity = "Legendary", opens = 0, of = 60 },
		{ nest = 2, rarity = "Common", opens = 0, of = 60 },
	}
end)
next_("their things")
Bases.touch(ava)
tick(6)
next_("hatching")
for n = 1, 2 do
	stand(Plot.Nests[n] + Vector3.new(-4, -0.6, 0))
	for _ = 1, 40 do
		tick(0.1)
		if find("Home/Use").Visible and string.find(find("Home/Use/Face/Title").Text, "Open", 1, true) then
			break
		end
	end
	local had = #save().pets
	use()
	for _ = 1, 60 do
		tick(0.5)
		if find("Reveal/Card") and find("Reveal/Card").Visible then
			break
		end
	end
	check("one opens", #save().pets == had + 1, n)
	tick(2)
	if find("Reveal/Next") then
		press("Reveal/Next")
	end
	tick(3)
end
next_("menus")
stand(Plot.Arrive)
tick(1)
local shown = {}
for _, b in find("Home/Menus"):GetChildren() do
	if b:IsA("GuiButton") and b.Visible and b.Name ~= "Phone" and b.Name ~= "Friends" and b.Name ~= "Owner" then
		table.insert(shown, b.Name)
	end
end
for _, name in shown do
	press("Home/Menus/" .. name)
	tick(1)
	-- (And the pages of it.)
	local head = find("Panel/Shade/Window/Head")
	local tabs = {}
	for _, t in if head then head:GetChildren() else {} do
		if string.sub(t.Name, 1, 3) == "Tab" then
			table.insert(tabs, t.Name)
		end
	end
	for _, t in tabs do
		if find("Panel/Shade/Window/Head/" .. t) then
			press("Panel/Shade/Window/Head/" .. t)
			tick(0.5)
		end
	end
	Panel.close(true)
	tick(0.4)
end
check("the menus were opened", #shown >= 6, table.concat(shown, " "))
next_("the phone")
do
	press("Home/Menus/Phone")
	tick(1)
	for _, app in { "Pet Flaps", "Pet Dunks", "Petstagram", "Cuddle" } do
		Load.signalOf(Handset.peek().parts.front:FindFirstChild(app), "Activated"):Fire()
		tick(1.5)
		check("the phone: " .. app, Handset.peek().current ~= nil and Handset.peek().current.name == app)
		Load.signalOf(Handset.peek().parts.back, "Activated"):Fire()
		tick(0.5)
	end
	Handset.close()
	tick(1)
end
next_("another arena")
battle(100)
Play.untilPhase("Results", 100)
tick(6)
press("Fight/Leave")
tick(0.3)
if ava:GetAttribute("Place") == "arena" then
	press("Fight/Leave")
end
tick(5)
next_("a show")
do
	local Shows = Load.module("src/server/Services/Shows")
	stand(Plot.Arrive)
	Load.server = true
	Shows.begin("Thunder", Workspace:GetServerTimeNow() + 0.5, 4)
	Load.server = false
	tick(16)
	Load.server = true
	Shows.stop()
	Load.server = false
	tick(4)
end
next_("a show in a battle")
do
	local Shows = Load.module("src/server/Services/Shows")
	-- (From as they press PLAY: its part begins as the round does.)
	Load.server = true
	Shows.begin("Meteors", Workspace:GetServerTimeNow() + 4, 4)
	Load.server = false
	battle(50)
end
finish()

---------------------------------------------------------------------------------------------------
-- What came of it
---------------------------------------------------------------------------------------------------
local function tree(node, most, depth)
	table.sort(node.order, function(a, b)
		return a.took - a.away > b.took - b.away
	end)
	for k, n in node.order do
		local ms = (n.took - n.away) * 1000 / part.slow
		if k > 6 or ms < most * 0.08 or ms < 0.7 then
			break
		end
		print(string.format("%s%5.1f ms  %4d made  %s%s", string.rep("  ", depth), ms, n.made, n.name, if n.times > 1 then " x" .. n.times else ""))
		tree(n, most, depth + 1)
	end
end
print(string.format("%-18s %7s %8s %8s %7s %7s %6s", "", "frames", "average", "worst", ">33 ms", "made", "busy"))
local all, frames, worst, long, made = 0, 0, 0, 0, 0
for _, p in parts do
	print(string.format("%-18s %7d %5.1f ms %5.0f ms %8d %7d %5.2fx", p.name, #p.frames, p.average, p.worst, p.long, p.made, p.slow))
	all, frames = all + p.average * #p.frames, frames + #p.frames
	worst, long, made = math.max(worst, p.worst), long + p.long, math.max(made, p.made)
end
print(string.format("%-18s %7d %5.1f ms %5.0f ms %8d %7d", "all of it", frames, all / frames, worst, long, made))
print(string.format("\n%-18s %8s %8s %10s %9s  %s", "the server", "average", "worst", "messages", "bytes", "written on things (each a second)"))
for _, p in parts do
	local seconds = math.max(1, p.ticks) / 20
	local names = {}
	for name, n in p.wrote do
		if n / seconds > 1 then
			table.insert(names, { name = name, n = n / seconds })
		end
	end
	table.sort(names, function(a, b)
		return a.n > b.n
	end)
	local words = {}
	for k = 1, math.min(6, #names) do
		table.insert(words, string.format("%s %d", names[k].name, names[k].n + 0.5))
	end
	print(string.format("%-18s %5.1f ms %5.0f ms %8.1f/s %7.0f/s  %s  (biggest: %s %d)", p.name, p.tick / math.max(1, p.ticks) / p.slow, p.tock / p.slow, p.said / seconds, p.bytes / seconds, table.concat(words, ", "), p.what, p.most))
end
if deep then
	for _, p in parts do
		if not only or string.find(p.name, only, 1, true) then
			part = p
			table.sort(p.frames, function(a, b)
				return a.ms > b.ms
			end)
			print("\n== " .. p.name)
			for k = 1, math.min(if only then 15 else 6, #p.frames) do
				local f = p.frames[k]
				if f.ms > 8 then
					print(string.format("frame %d: %.1f ms, %d made", f.n, f.ms, f.made))
					tree(f, f.ms, 1)
				end
			end
		end
	end
end
-- (A copy of something is what it was: every piece there, where it was, and the parts that move its own.)
do
	local Pet, Pets, Cocoon = Load.module("src/shared/Models/Pet"), Load.module("src/shared/Pets"), Load.module("src/shared/Models/Cocoon")
	local odd = nil
	local function same(what, a, b)
		local x, y = a.model:GetDescendants(), b.model:GetDescendants()
		if #x ~= #y then
			odd = odd or what .. " has " .. #y .. " of " .. #x
			return
		end
		for k, one in x do
			local two = y[k]
			if one == two or one.Name ~= two.Name or one.ClassName ~= two.ClassName or (one:IsA("BasePart") and (one.CFrame ~= two.CFrame or one.Size ~= two.Size or one.Color ~= two.Color)) then
				odd = odd or what .. ": " .. one.Name
			end
		end
		local function through(p, q)
			for k, v in p do
				if typeof(v) == "Instance" then
					local whose = if v == a.model then b.model else y[table.find(x, v)]
					if q[k] ~= whose then
						odd = odd or what .. ": " .. tostring(k)
					end
				elseif type(v) == "table" then
					through(v, q[k])
				elseif q[k] ~= v then
					odd = odd or what .. ": " .. tostring(k)
				end
			end
		end
		through(a, b)
	end
	for _, pet in Pets.list do
		for _, coat in { "", "Gold" } do
			local with = if coat ~= "" then coat else nil
			same(pet.id .. " " .. coat, Pet.build(pet.id, Load.CFrame.new(), nil, with), Pet.build(pet.id, Load.CFrame.new(), nil, with))
		end
	end
	for rarity in Config.Rarities do
		same(rarity, Cocoon.build(rarity, Load.CFrame.new()), Cocoon.build(rarity, Load.CFrame.new()))
	end
	check("a copied pet or cocoon is the same in every piece as one that's made", odd == nil, odd)
end
-- The limits. None of them is a time: a busy machine makes every frame long, but it doesn't make one of them forty
-- times as long as the rest. (What they were when this was written: 12 times, 924 things, 17 times and 5 messages a
-- second; and with the machine as busy as it gets, 18 times and 51 times. The freezes they're for were near 200.)
do
	local average = all / frames
	local many, late, stuck, loud = nil, nil, nil, nil
	for _, p in parts do
		for _, f in p.frames do
			if f.made > (if p.name == "joining" and f.n == 1 then 2500 else 1200) then
				many = many or string.format("%s, frame %d: %d", p.name, f.n, f.made)
			end
		end
		if p.worst > average * 40 then
			late = late or string.format("%s: %.0f ms, and most are %.1f", p.name, p.worst, average)
		end
	end
	local ticks, tick_ = 0, 0
	for _, p in parts do
		ticks, tick_ = ticks + p.ticks, tick_ + p.tick / p.slow
	end
	for _, p in parts do
		if p.tock / p.slow > tick_ / ticks * 100 then
			stuck = stuck or string.format("%s: %.0f ms, and most are %.1f", p.name, p.tock / p.slow, tick_ / ticks)
		end
		local seconds = math.max(1, p.ticks) / 20
		if p.said / seconds > 15 or p.bytes / seconds > 8000 then
			loud = loud or string.format("%s: %.0f messages and %.0f bytes a second", p.name, p.said / seconds, p.bytes / seconds)
		end
		for name, n in p.wrote do
			-- (Eight people's worth, a couple of times a second each.)
			if n / seconds > 16 then
				loud = loud or string.format("%s: %s written %.0f times a second", p.name, name, n / seconds)
			end
		end
	end
	check("no frame makes a great many things at once (client/Spare is for that)", many == nil, many)
	check("no frame's a freeze beside the rest of them", late == nil, late)
	check("no tick of the server's one either", stuck == nil, stuck)
	check("the server says no more than it needs to", loud == nil, loud)
end
check("nothing broke, on any frame", next(Play.broken) == nil)
Load.done()
