-- Eight people doing whatever they like, for a long time: rounds and her battle at once, coming and
-- going in the middle of both, pressing everything, sending nonsense, respawning, leaving the game and
-- coming back. Nothing in particular is expected, only that what must always be true is, all along.
-- lune run tests/soak.luau [seed] [minutes]
local process = require("@lune/process")
local Load = require("./load")
local check = Load.check
local Vector3, Instance, CFrame = Load.Vector3, Load.Instance, Load.CFrame
local Workspace = Load.dm:GetService("Workspace")
local Storage = Load.dm:GetService("ReplicatedStorage")
local Config = Load.module("src/shared/Config")
local Seasons = Load.module("src/shared/Seasons")
local Domain = Load.module("src/shared/Domain")
local seed, minutes = tonumber(process.args[1] or "1"), tonumber(process.args[2] or "12")
local random = Load.Random.new(seed)
Load.clock = Seasons.utc(2026, 9, 9) + 9 * 3600 - 5000 -- (five in the morning in New York)
Load.kicked = {}
Load.waits = true -- (a new body takes a moment, and everything else goes on during it)
Load.module("src/server/Main")
local Bases = Load.module("src/server/Services/Bases")
local Court = Load.module("src/server/Services/Court")
local Lift = Load.module("src/server/Services/Lift")
local Round = Load.module("src/server/Services/RoundService")
local state = Storage.Vespera
local Products = Load.module("src/shared/Products")
for k, item in Products.list do
	item.product = 7000 + k
end
local E = Config.Vespera

local function character(name)
	local m = Instance.new("Model")
	m.Name = name
	for _, spec in { { "HumanoidRootPart", 3 }, { "Head", 4.6 }, { "Torso", 3 } } do
		local p = Instance.new("Part")
		p.Name = spec[1]
		p.Size = Vector3.new(2, if spec[1] == "Head" then 1.2 else 2, 1)
		p.CFrame = CFrame.new(0, spec[2], 0)
		p.Parent = m
	end
	local h = Instance.new("Humanoid")
	h.RigType = Load.roblox.Enum.HumanoidRigType.R6
	h.Health = 100
	h.Parent = m
	m.PrimaryPart = m.HumanoidRootPart
	m.Parent = Workspace
	return m
end
local here = {} -- by seat: the player sitting there, if they're in the game
local function join(k)
	local p = Instance.new("Player")
	p.Name, p.UserId, p.DisplayName = "Player" .. k, 600 + k, "Player" .. k
	p.Character = character(p.Name)
	table.insert(Load.players, p)
	here[k] = { player = p, k = k, goal = Vector3.new(), since = Load.clock }
	Load.joined:Fire(p)
end
local function quit(k)
	local p = here[k].player
	here[k] = nil
	table.remove(Load.players, table.find(Load.players, p))
	Load.left:Fire(p)
	if p.Character then
		p.Character:Destroy()
	end
end
local function ask(p, what, about)
	Load.signalOf(Storage.Remotes.Ask, "OnServerEvent"):Fire(p, what, about)
end
local function press(p, button)
	Load.signalOf(Storage.Remotes.Press, "OnServerEvent"):Fire(p, button)
end
local function any(list)
	return list[random:NextInteger(1, #list)]
end

local JUNK = { 0 / 0, 1e308, -1, "", "enter", "leave", "ready", "call", "skip", "again", {}, { buy = 1 }, { buy = 0 / 0 }, { buy = "1" }, { buy = { 1 } }, { act = "vespera", what = "open", minutes = 60 }, string.rep("x", 5000), true }
local HOME = { "ride", "ride", "vespera", "vespera", "vespera", "all", "train", "open", "sellPet", "upgradePet", "weapon", "ability", "style", "space", "skip", "buddy", "home", "again", "owner", "setting", "code", "zzz" }
local counts = { rides = 0, enters = 0, quits = 0, fights = 0, won = 0, lost = 0, resets = 0, paid = 0 }

local function live(s)
	local p = s.player
	-- (Their screen says when the island's there, as a real one does.)
	if not s.landed and Bases.saveOf(p) then
		s.landed = true
		ask(p, "landed")
	end
	local place = p:GetAttribute("Place")
	local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	-- About: at a run, never faster than anybody could.
	if root and not root.Anchored and place ~= "home" then
		local at = root.CFrame.Position
		local middle = if place == "domain" then Domain.CENTRE else Vector3.new(0, 0, 0)
		local peek = Court.peek()
		if random:NextNumber() < 0.03 then
			s.goal = Vector3.new(random:NextNumber(-40, 40), 0, random:NextNumber(-40, 40))
			if place == "domain" and peek.fight and random:NextNumber() < 0.6 then
				s.goal = peek.fight.at + Vector3.new(random:NextNumber(-7, 7), 0, random:NextNumber(-7, 7))
			end
		end
		-- (The moonblooms, when they're out: most of the time.)
		local blooms = if place == "domain" and peek.fight and state:GetAttribute("BloomsTo") then peek.fight.blooms else nil
		if blooms and #blooms > 0 and s.k % 5 ~= 0 then
			local b = blooms[s.k % #blooms + 1]
			for _, other in blooms do
				b = if b.lit then other else b
			end
			s.goal = b.at
		end
		local gap = middle + s.goal - at
		gap = Vector3.new(gap.X, 0, gap.Z)
		if gap.Magnitude > 1 then
			local go = gap.Unit * math.min(gap.Magnitude, 1.5)
			local to = at + go
			local look = if place == "domain" and peek.fight then middle + peek.fight.at else to + go
			look = Vector3.new(look.X, to.Y, look.Z)
			if (look - to).Magnitude > 0.1 then
				p.Character:PivotTo(CFrame.lookAt(to, look))
			end
		end
	end
	local dice = random:NextNumber()
	if place ~= "home" and dice < 0.3 then
		press(p, any({ "action", "action", "action", "grab", "boost", "ability1", "ability2", "drop", "nonsense", 7 }))
	elseif dice < 0.33 and (place == "home" or random:NextNumber() < 0.12) then
		local what = any(HOME)
		local about = if random:NextNumber() < 0.5 then any(JUNK) else nil
		if what == "vespera" and random:NextNumber() < 0.7 then
			about = "enter"
		end
		ask(p, what, about)
	elseif dice < 0.3306 then
		-- (Paid for with Robux: anything there is, anywhere, whatever they have already.)
		local item = any(Products.list)
		counts.paid += 1
		ask(p, "buy", item.id)
		Load.services.MarketplaceService.ProcessReceipt({ PlayerId = p.UserId, ProductId = item.product, PurchaseId = "soak-" .. counts.paid })
	elseif place == "domain" and state:GetAttribute("Stage") == "Gather" and dice < 0.36 then
		ask(p, "vespera", "ready")
	elseif dice > (if place == "domain" and state:GetAttribute("Stage") ~= "Fight" then 0.997 else 0.99985) and p.Character then
		-- (They reset their character: Roblox makes them a new one.)
		counts.resets += 1
		p.Character:Destroy()
		p.Character = character(p.Name)
		Load.signalOf(p, "CharacterAdded"):Fire(p.Character)
	end
end

local wrong = {}
local function must(what, ok, about)
	if not ok and not wrong[what] then
		wrong[what] = string.format("at %.1f: %s", Load.clock % 10000, tostring(about))
	end
end
-- In a round: always somebody with empty hands, and no computer players among a crowd of real ones.
local short, crowded = 0, 0
local rounds = { looks = 0, full = 0, fewest = math.huge }
local function fair()
	local r = Round.peek()
	local m = r.match
	if r.phase ~= "Fight" or not m or r.endsAt - Load.clock <= Config.Round.finalTime + 1 then
		short, crowded = 0, 0
		return
	end
	local people, fighters, things = 0, 0, 0
	local idle = 0
	for id, f in m.contest.fighters do
		fighters += 1
		people += if r.riders[id] then 1 else 0
		idle += if r.riders[id] or f.holding then 0 else 1
	end
	for _ in m.things do
		things += 1
	end
	rounds.looks += 1
	rounds.full += if people >= Config.Round.enough then 1 else 0
	rounds.fewest = math.min(rounds.fewest, fighters - things)
	-- (Somebody has just gone: it's put right a moment later.)
	short = if things < fighters then 0 else short + 1
	must("always fewer cocoons than fighters", short < 5, things .. " for " .. fighters)
	crowded = if people >= Config.Round.enough and idle > 0 and fighters > things + 1 then crowded + 1 else 0
	must("no computer players in a round full of people", crowded < 5, people .. " people, " .. fighters .. " fighters, " .. things .. " cocoons")
end
local dust = {}
local lastStage = "Idle"
local miscounted, deserted = 0, 0
local function look()
	fair()
	local peek = Court.peek()
	local n = 0
	for id, g in peek.guests do
		n += 1
		must("a guest is somebody in the game", table.find(Load.players, g.player) ~= nil, id)
	end
	-- (It's put right a moment later.)
	miscounted = if state:GetAttribute("Count") == n then 0 else miscounted + 1
	must("nobody's counted who isn't there", miscounted < 3, state:GetAttribute("Count") .. " " .. n)
	must("never more than fit", n <= E.most, n)
	local stage = state:GetAttribute("Stage")
	if stage ~= lastStage then
		counts.fights += if stage == "Fight" then 1 else 0
		counts.won += if stage == "Won" then 1 else 0
		counts.lost += if stage == "Lost" then 1 else 0
		lastStage = stage
	end
	deserted = if n > 0 or stage == "Idle" or stage == "Won" or stage == "Lost" then 0 else deserted + 1
	must("nobody there means nothing going on", deserted < 3, stage)
	for _, s in here do
		local p = s.player
		local save = Bases.saveOf(p)
		local guest = peek.guests["p" .. p.UserId]
		local place = p:GetAttribute("Place")
		if save then
			must("money is always a number, and never less than nothing", save.money == save.money and save.money >= 0 and save.money < 1e12, save.money)
			must("no more Extra Times or Hatch Nows than there's room for", save.extra >= 0 and save.extra <= Config.Extra.most and save.rush >= 0 and save.rush <= Config.Rush.most, save.extra .. " " .. save.rush)
			for _, h in save.hatching do
				must("a cocoon's wait is a real one", h.of > 0 and h.opens == h.opens and h.opens - Load.clock - 5000 <= h.of + 1, h.of .. " " .. (h.opens - Load.clock - 5000))
			end
			must("an entry is only owed to somebody who's in", save.vespera.paid == 0 or guest ~= nil, save.vespera.paid)
			must("...and never twice", save.vespera.paid <= E.cost, save.vespera.paid)
			must("one big reward a day, and five little ones", save.vespera.dust <= E.reward.dust + E.again.most * E.again.dust, save.vespera.dust)
			must("...never less", save.vespera.dust >= (dust[p.UserId] or 0), save.vespera.dust)
			dust[p.UserId] = save.vespera.dust
		end
		if place ~= s.was then
			s.was = place
			counts.rides += if place == "arena" then 1 else 0
		end
		must("whoever's in the arena is in a round, or waiting for one", place ~= "arena" or Round.isAboard(p), place)
		must("in one place at a time", not (guest and Round.isAboard(p)), place)
		if guest and not Lift.moving(p) and guest.arrived then
			must("a guest is in the Domain", place == "domain", place)
		end
		if place == "domain" and not Lift.moving(p) then
			must("whoever's in the Domain is a guest", guest ~= nil, stage)
			local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if root then
				local at = root.CFrame.Position - Domain.CENTRE
				-- (A new body appears on the island, and is moved a moment later.)
				s.astray = if at.Magnitude < 400 then 0 else (s.astray or 0) + 1
				must("...and on her side of the sky", s.astray < 2, at)
			end
		end
	end
	local marks = 0
	for _, c in Workspace.Court:GetChildren() do
		marks += if string.sub(c.Name, 1, 4) == "Moth" then 1 else 0
	end
	must("moths don't pile up", marks <= E.attacks.Brood.most + 4, marks)
	must("nothing of hers is left out when it's over", stage == "Fight" or stage == "Won" or marks == 0, marks)
end

for k = 1, 8 do
	join(k)
end
local from = os.clock()
local steps = math.floor(minutes * 600)
local slowest = 0
for step = 1, steps do
	Load.clock += 0.1
	for k = 1, 8 do
		local s = here[k]
		if s then
			live(s)
			-- (Money enough to go where they like, now and then.)
			local save = Bases.saveOf(s.player)
			if save and random:NextNumber() < 0.004 then
				save.money += 3000
				save.step = 0
			end
			if random:NextNumber() < 0.0003 then
				counts.quits += 1
				quit(k)
			end
		elseif random:NextNumber() < 0.02 then
			join(k)
		end
	end
	local a = os.clock()
	Load.heartbeat:Fire(0.1)
	Load.catchUp()
	slowest = math.max(slowest, os.clock() - a)
	-- (They hit her a good deal harder than people, so there's time for a lot of battles; and in one of
	-- them in three, they're no good at all.)
	local peek = Court.peek()
	if peek.fight and peek.stage == "Fight" and step % 20 == 0 then
		for id, g in peek.guests do
			if g.fighting and random:NextNumber() < 0.5 then
				if counts.fights % 3 == 2 then
					if peek.contest.fighters[id] then
						peek.contest.fighters[id].health = math.min(peek.contest.fighters[id].health, 8)
					end
				else
					peek.fight:strike(id, 160, Load.clock)
				end
			end
		end
	end
	if step % 5 == 0 then
		look()
	end
	if #Load.sent > 4000 then
		table.clear(Load.sent)
	end
end
local took = os.clock() - from
for what, about in wrong do
	check(what, false, about)
end
check(string.format("%d minutes: %d battles (%d won, %d lost), %d left the game, %d respawned, and everything that must be true was", minutes, counts.fights, counts.won, counts.lost, counts.quits, counts.resets), next(wrong) == nil and counts.fights > 2)
check("the server keeps up", took / steps < 0.02, string.format("%.1f ms a step, %.0f at worst", took / steps * 1000, slowest * 1000))
print(string.format("%d battles (%d won, %d lost), %d rides, %d left the game, %d respawned; %.0f s, %.2f ms a step, %.0f ms at worst", counts.fights, counts.won, counts.lost, counts.rides, counts.quits, counts.resets, took, took / steps * 1000, slowest * 1000))
print(string.format("%d looks at a round, %d with five or more real people; at the tightest, %s more fighters than cocoons", rounds.looks, rounds.full, tostring(rounds.fewest)))
Load.done()
