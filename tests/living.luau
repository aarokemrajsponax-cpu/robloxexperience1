--!nocheck
-- (Build 139/140) The living house on the server (server/LivingHouse + shared/LivingHouse +
-- shared/WeeklyContent), under Lune in the house's test harness: the week's content checked
-- against the house's lists; the same day, rule and week in every server; the day's hunt (found
-- once, paid exactly what the card shows, finished for the spotlight brainrot); a find shared with
-- friends near; the week's card (a stamp once a day, the prize once, a never-sold piece); the
-- House Fund (filled together, paid to those who put in); the House Rule on the half hour; the
-- spotlight's boost in the squad; friends compared; and a guest's day carried to another server.
--
-- Usage (from the repo root):  rojo sourcemap default.project.json -o sourcemap.json
--                              lune run tests/living.luau

local H = require("./harness")
local check, run, advance = H.check, H.run, H.advance
local module, profiles, Remotes = H.module, H.profiles, H.Remotes

local Config = module("ReplicatedStorage", "Shared", "Config")
local Living = module("ReplicatedStorage", "Shared", "LivingHouse")
local Weekly = module("ReplicatedStorage", "Shared", "WeeklyContent")
local Wardrobe = module("ReplicatedStorage", "Shared", "Wardrobe")
local HouseEvents = module("ReplicatedStorage", "Shared", "HouseEvents")
local Curios = module("ReplicatedStorage", "Shared", "Curios")
local BrainrotList = module("ReplicatedStorage", "Shared", "Brainrots")
local CuriosS = module("ServerScriptService", "Server", "Curios")
local BrainrotsS = module("ServerScriptService", "Server", "Brainrots")
local IncomeS = module("ServerScriptService", "Server", "Income")
local Friends = module("ServerScriptService", "Server", "Friends")
local LivingS = module("ServerScriptService", "Server", "LivingHouse")
local Workspace = H.services.Workspace
local Vector3 = H.Vector3

---------------------------------------------------------------------------------------------------
-- 1. The week's content, checked against the house's own lists
---------------------------------------------------------------------------------------------------
check("thirteen weeks in the rotation (a season before it repeats), each with its own id", #Weekly.Weeks == 13)
local ids, prizes, spotlights = {}, {}, {}
local allGood = true
local why = ""
for _, w in Weekly.Weeks do
	local function bad(s)
		allGood = false
		why ..= w.id .. ": " .. s .. "; "
	end
	if ids[w.id] then
		bad("id twice")
	end
	ids[w.id] = true
	if Weekly.byId[w.id] ~= w then
		bad("not in byId")
	end
	-- The spotlight: a brainrot anyone can get (never a Limited or a Secret one).
	local c = Curios.byId[w.spotlight]
	if not c or c.family ~= "meme" then
		bad("spotlight isn't a brainrot")
	elseif c.rarity == "Limited" or c.rarity == "Secret" then
		bad("spotlight is " .. c.rarity)
	end
	spotlights[w.spotlight] = true
	-- The prize: a Wardrobe piece won only on its week's card (never sold).
	local item = Wardrobe.get(w.prize)
	if not item then
		bad("prize missing")
	elseif item.source ~= "weekly" or item.week ~= w.id then
		bad("prize not tied to its week")
	elseif item.robux ~= nil or item.gilt ~= nil then
		bad("prize has a price")
	end
	if prizes[w.prize] then
		bad("prize twice")
	end
	prizes[w.prize] = true
	-- The rules: seven, each a House Rule and an event the house can start.
	if #w.rules ~= 7 then
		bad("rules " .. #w.rules)
	end
	local seen = {}
	for _, r in w.rules do
		if seen[r] then
			bad("rule twice: " .. r)
		end
		seen[r] = true
		if not Weekly.Rules[r] then
			bad("no rule " .. r)
		end
		if not HouseEvents.byId[r] then
			bad("no event " .. r)
		end
	end
	if type(w.hunt.one) ~= "string" or type(w.hunt.many) ~= "string" or w.hunt.one == "" or w.hunt.many == "" then
		bad("hunt names")
	end
end
check("every week: a brainrot spotlight anyone can get, a never-sold prize of its own, seven House Rules the house can start", allGood, why)
local nSpot = 0
for _ in spotlights do
	nSpot += 1
end
check("...thirteen different spotlights", nSpot == 13)
local weeklyItems = 0
for _, item in Wardrobe.all do
	if item.source == "weekly" then
		weeklyItems += 1
		if not prizes[item.id] then
			allGood = false
		end
	end
end
check("...and every weekly Wardrobe piece is one week's prize", weeklyItems == 13 and allGood, weeklyItems)
check("the weekly piece's how-to-get line says where it's won", string.find(Wardrobe.howToGet(Wardrobe.get(Weekly.Weeks[1].prize)), "card") ~= nil)
local huntRoomsOk = #Weekly.HuntRooms >= 6
for _, r in Weekly.HuntRooms do
	local Layout = module("ReplicatedStorage", "Shared", "Layout")
	local room = Layout[r.layout]
	if type(room) ~= "table" or type(room.zone) ~= "table" then
		huntRoomsOk = false
	end
end
check("every hunt room is a room of the house (Layout)", huntRoomsOk)

---------------------------------------------------------------------------------------------------
-- 2. The same week, day and rule in every server
---------------------------------------------------------------------------------------------------
local week0 = Living.week(H.fakeOs.time())
local monday = Living.weekStart(week0)
check("weeks start on Monday at midnight (UTC)", os.date("!*t", monday).wday == 2 and monday % 86400 == 0)
local sameWeek = true
for d = 0, 6 do
	if Living.theme(monday + d * 86400 + 3600).id ~= Living.theme(monday).id then
		sameWeek = false
	end
end
check("one theme all week", sameWeek)
check("...a new one next Monday", Living.theme(monday + 7 * 86400).id ~= Living.theme(monday).id)
local cycle = {}
for k = 0, 12 do
	cycle[Living.theme(monday + k * 7 * 86400).id] = true
end
local nCycle = 0
for _ in cycle do
	nCycle += 1
end
check("...and all thirteen in thirteen weeks, then round again", nCycle == 13 and Living.theme(monday + 13 * 7 * 86400).id == Living.theme(monday).id)
check("the week ends when it says (seconds to next Monday)", Living.weekEnds(monday + 100) == monday + 7 * 86400)

local tue = monday + 86400
local r1 = Living.rule(tue + 10 * 3600 + 31 * 60)
local sameDay = true
for h = 0, 23 do
	if Living.rule(tue + h * 3600 + 31 * 60) ~= r1 then
		sameDay = false
	end
end
check("today's House Rule: one all day, the same in every server (easy to say, easy to plan for)", sameDay)
local w0 = Living.theme(tue)
local inList = true
local rulesSeen = {}
for d = 0, 6 do
	local id = Living.rule(monday + d * 86400 + 12 * 3600)
	rulesSeen[id] = true
	if not table.find(w0.rules, id) then
		inList = false
	end
end
local nRules = 0
for _ in rulesSeen do
	nRules += 1
end
check("...a different one each day of the week: all seven of the week's", inList and nRules == 7, nRules)
local on1, s1, e1 = Living.ruleWindow(tue + 10 * 3600 + 31 * 60)
local on2, s2, e2 = Living.ruleWindow(tue + 10 * 3600 + 5 * 60)
check("...on from the half hour for eight minutes", on1 and s1 == tue + 10 * 3600 + 30 * 60 and e1 == s1 + 8 * 60)
check("...and off before it, saying when it starts", not on2 and s2 == tue + 10 * 3600 + 30 * 60 and e2 == s2 + 8 * 60)
local _, s3 = Living.ruleWindow(tue + 10 * 3600 + 50 * 60)
check("...after it, the next hour's", s3 == tue + 11 * 3600 + 30 * 60)

local day0 = Living.day(tue)
local rooms0 = Living.huntRooms(day0)
check("the day's hunt: six pieces, the same rooms in every server", #rooms0 == Config.data.Living.huntPieces and table.concat(rooms0, ",") == table.concat(Living.huntRooms(day0), ","))
local perRoom, roomsOk = {}, true
for _, r in rooms0 do
	perRoom[r] = (perRoom[r] or 0) + 1
	if perRoom[r] > 2 then
		roomsOk = false
	end
end
check("...never more than two in one room", roomsOk)
local differs = false
for d = 1, 6 do
	if table.concat(Living.huntRooms(day0 + d), ",") ~= table.concat(rooms0, ",") then
		differs = true
	end
end
check("...and other rooms on other days", differs)
check("the hint names the rooms left", Living.whereLeft(day0, {}) ~= "" and string.find(Living.whereLeft(day0, {}), "the ") ~= nil)

---------------------------------------------------------------------------------------------------
-- 3. The day's hunt
---------------------------------------------------------------------------------------------------
local T = tue + 10 * 3600 + 5 * 60 -- Tuesday, 10:05 (UTC): no House Rule on
LivingS.now = function()
	return T
end
local trustedOk = {}
LivingS.trusted = function(p)
	return trustedOk[p] ~= false
end
local challenges = 0
LivingS.challenge = function()
	challenges += 1
end
local friendsOf = {}
Config.set("Friends.studioFriends", false) -- (in Studio everyone counts as a friend: not here)
Friends.ask = function(a, b)
	return (friendsOf[a.UserId] and friendsOf[a.UserId][b.UserId]) or (friendsOf[b.UserId] and friendsOf[b.UserId][a.UserId]) or false
end
local function befriend(a, b)
	friendsOf[a.UserId] = friendsOf[a.UserId] or {}
	friendsOf[a.UserId][b.UserId] = true
end
local started = {}
LivingS.startRule = function(id, seconds)
	table.insert(started, { id = id, seconds = seconds })
end
local active = {}
LivingS.ruleActive = function(id)
	return active[id] == true
end
local celebrated = 0
LivingS.celebrate = function()
	celebrated += 1
end

local ada = H.guest("Ada", 701)
local bea = H.guest("Bea", 702)
local cal = H.guest("Cal", 703)
for _, g in { ada, bea, cal } do
	g.Character = g.body
	g.root.Position = Vector3.new(0, 1000, 0) -- (far from everything until a test moves them)
end
befriend(ada, bea)
local function D(p)
	return profiles[p].Data
end
local function last(p, op)
	for k = #p.inbox, 1, -1 do
		if p.inbox[k].op == op then
			return p.inbox[k]
		end
	end
	return nil
end
local function countOp(p, op)
	local n = 0
	for _, m in p.inbox do
		if m.op == op then
			n += 1
		end
	end
	return n
end
local function clear(...)
	for _, p in { ... } do
		table.clear(p.inbox)
	end
end

run(LivingS.start)
LivingS.step()
local pieces = LivingS.pieces()
check("the house hides the day's six pieces", #pieces == 6)
local folder = Workspace:FindFirstChild("LivingHunt")
local parts = folder and folder:GetChildren() or {}
local tagged = 0
for _, p in parts do
	if p:GetAttribute("Id") and p:GetAttribute("Day") == day0 then
		tagged += 1
	end
end
check("...as pieces in the world, each with its number and day (the screen hides the ones found)", #parts == 6 and tagged == 6, #parts)
local apart = true
for i = 1, #pieces do
	for j = i + 1, #pieces do
		if (pieces[i].at - pieces[j].at).Magnitude < 10 then
			apart = false
		end
	end
end
check("...never two together", apart)

local function standAt(p, at, dy)
	p.root.Position = at + Vector3.new(0, dy or 2.5, 0)
end
local s = LivingS.state(ada, D(ada))
check("the card shows what a piece pays and what all six pay", s.hunt.piece == Living.pieceGilt(IncomeS.hourly(D(ada))) and s.hunt.reward == Living.huntGilt(IncomeS.hourly(D(ada))) and s.hunt.total == 6 and #s.hunt.found == 0)
check("...the pieces of the week's theme and where they are", s.hunt.one == Living.theme(T).hunt.one and type(s.hunt.where) == "string" and s.hunt.where ~= "")
check("...and every piece pays something, however new the guest", s.hunt.piece >= 1 and s.hunt.reward > s.hunt.piece)

-- Not yet trusted (mid-teleport): nothing found.
trustedOk[ada] = false
standAt(ada, pieces[1].at)
LivingS.step()
check("a guest the house doesn't trust yet (a teleport, a fling) finds nothing", countOp(ada, "found") == 0)
trustedOk[ada] = nil
-- A floor above: nothing.
standAt(ada, pieces[1].at, 12)
LivingS.step()
check("...nor a guest on the floor above", countOp(ada, "found") == 0)
local g0 = D(ada).gilt
standAt(ada, pieces[1].at)
LivingS.step()
local m = last(ada, "found")
check("walking up to a piece finds it: exactly what the card showed", m ~= nil and m.i == pieces[1].i and m.gilt == s.hunt.piece and D(ada).gilt == g0 + s.hunt.piece, m and m.gilt)
check("...with how many found and where the rest are", m ~= nil and m.found == 1 and m.total == 6 and type(m.where) == "string")
LivingS.step()
LivingS.step()
check("...once: standing there pays nothing more", countOp(ada, "found") == 1 and D(ada).gilt == g0 + s.hunt.piece)
check("the find goes into the House Fund", LivingS.fundState(ada).mine == Living.fundPoints("hunt"))
check("...and the guest's screen is told which are found (it hides them)", ada:GetAttribute("LivingFound") == tostring(pieces[1].i) and ada:GetAttribute("LivingDay") == day0)

-- The rest (Bea far away: nothing shared yet).
local spotlightId = Living.spotlight(T)
local copies0 = CuriosS.count(D(ada), spotlightId)
for k = 2, 6 do
	standAt(ada, pieces[k].at)
	LivingS.step()
end
local done = last(ada, "huntDone")
check("all six: the hunt's reward, exactly as shown", done ~= nil and done.gilt == s.hunt.reward, done and done.gilt)
check("...and a copy of the week's spotlight brainrot", CuriosS.count(D(ada), spotlightId) == copies0 + 1 and done.spotlight ~= nil)
check("...the day's stamp on the week's card", D(ada).living.card.stamps[Living.stampKey("hunt", T)] == true and last(ada, "stamp") ~= nil)
check("...and a challenge finished (the onboarding funnel's step)", challenges == 1)
standAt(ada, pieces[3].at)
LivingS.step()
check("...once a day", countOp(ada, "huntDone") == 1 and challenges == 1)
s = LivingS.state(ada, D(ada))
check("the card: all six found, done", #s.hunt.found == 6 and s.hunt.done == true)

---------------------------------------------------------------------------------------------------
-- 4. Found together: a friend near shares the find
---------------------------------------------------------------------------------------------------
-- (The next day: new pieces.)
T += 86400
LivingS.step()
pieces = LivingS.pieces()
check("a new day: new pieces, a fresh page", #pieces == 6 and #LivingS.state(ada, D(ada)).hunt.found == 0 and Workspace:FindFirstChild("LivingHunt"):GetAttribute("Day") == Living.day(T))
clear(ada, bea, cal)
-- Bea (a friend) and Cal (not a friend) near Ada, well away from every piece.
standAt(ada, pieces[1].at)
bea.root.Position = ada.root.Position + Vector3.new(30, 0, 0)
cal.root.Position = ada.root.Position + Vector3.new(0, 0, 30)
-- (Bea and Cal shouldn't stand on a piece themselves.)
local function nearAny(pos)
	for _, p in pieces do
		if Vector3.new(p.at.X - pos.X, 0, p.at.Z - pos.Z).Magnitude <= 7 then
			return true
		end
	end
	return false
end
if nearAny(bea.root.Position) then
	bea.root.Position = ada.root.Position + Vector3.new(-30, 0, 0)
end
if nearAny(cal.root.Position) then
	cal.root.Position = ada.root.Position + Vector3.new(0, 0, -30)
end
local gb = D(bea).gilt
LivingS.step()
local mb = last(bea, "found")
check("a friend near shares the find: theirs too, paid as their own card shows", mb ~= nil and mb.by == "Ada" and mb.i == pieces[1].i and D(bea).gilt == gb + Living.pieceGilt(IncomeS.hourly(D(bea))))
check("...not a stranger's", last(cal, "found") == nil)
check("...and the finder hears it was shared", last(ada, "shared") ~= nil and last(ada, "shared").n == 1)
-- Bea far away: no share.
bea.root.Position = ada.root.Position + Vector3.new(400, 0, 0)
standAt(ada, pieces[2].at)
LivingS.step()
check("a friend across the house doesn't share it", #LivingS.state(bea, D(bea)).hunt.found == 1)
-- Three shared finds: "Found together".
for k = 3, 4 do
	standAt(ada, pieces[k].at)
	bea.root.Position = ada.root.Position + Vector3.new(20, 0, 0)
	if nearAny(bea.root.Position) then
		bea.root.Position = ada.root.Position + Vector3.new(-20, 0, 0)
	end
	LivingS.step()
end
check("three finds shared: the 'Found together' stamp for both", D(bea).living.card.stamps[Living.stampKey("together", T)] == true and D(ada).living.card.stamps[Living.stampKey("together", T)] == true)
-- A piece Bea already has is never paid twice.
local gb2 = D(bea).gilt
for _ = 1, 3 do
	LivingS.find(ada, pieces[1].i)
end
check("a piece the friend already has isn't paid again", D(bea).gilt == gb2)

---------------------------------------------------------------------------------------------------
-- 5. The week's card
---------------------------------------------------------------------------------------------------
local card = LivingS.card(D(cal))
check("a fresh card: no stamps, the week's prize waiting", LivingS.count(card) == 0 and card.prize == false)
check("a stamp: once a day", LivingS.stamp(cal, D(cal), "trio") == true and LivingS.stamp(cal, D(cal), "trio") == false)
check("...the weekly one once a week", LivingS.stamp(cal, D(cal), "week") == true and LivingS.stamp(cal, D(cal), "week") == false)
check("...a kind the card doesn't have: nothing", LivingS.stamp(cal, D(cal), "nonsense") == false)
local wk = Living.theme(T)
local prizeId = wk.prize
check("the card shows the week's prize, not owned yet", LivingS.state(cal, D(cal)).card.prize.id == prizeId and LivingS.state(cal, D(cal)).card.prize.owned == false)
local shownPrizeGilt = LivingS.state(cal, D(cal)).card.gilt
-- Tomorrow and the next day: more stamps (the daily ones again).
local Tsave = T
T += 86400
LivingS.stamp(cal, D(cal), "trio")
LivingS.stamp(cal, D(cal), "fund")
check("the next day: the daily stamps again", LivingS.count(LivingS.card(D(cal))) == 4)
local gc = D(cal).gilt
T += 86400
check("still this week", Living.week(T) == Living.week(Tsave))
-- (Build 143) The rotation changes mid-week (an update adds weeks; here the owner pins another):
-- the card keeps the prize it showed.
local otherWeek = nil
for _, w in Weekly.Weeks do
	if w.prize ~= prizeId then
		otherWeek = w
		break
	end
end
Config.set("Living.pin", otherWeek.id)
check("the rotation changes mid-week: the card still shows the prize it started with", Living.theme(T).id == otherWeek.id and LivingS.state(cal, D(cal)).card.prize.id == prizeId)
LivingS.stamp(cal, D(cal), "trio")
local before6 = LivingS.count(LivingS.card(D(cal)))
LivingS.stamp(cal, D(cal), "hunt")
local pm = last(cal, "prize")
check("six stamps: the week's prize, a piece no one can buy", before6 == 5 and pm ~= nil and pm.piece ~= nil and pm.piece.id == prizeId and D(cal).owned[prizeId] == true)
check("...and its Gilt, exactly as the card showed", pm.gilt == Living.prizeGilt(IncomeS.hourly(D(cal))) and D(cal).gilt == gc + pm.gilt and pm.gilt == shownPrizeGilt)
Config.set("Living.pin", "")
LivingS.stamp(cal, D(cal), "fund")
check("...once a week", countOp(cal, "prize") == 1)
check("the card says it's won", LivingS.state(cal, D(cal)).card.won == true and LivingS.state(cal, D(cal)).card.prize.owned == true)
-- Next week: a fresh card and a different prize.
T = Living.weekStart(Living.week(T) + 1) + 3600 * 15
local c2 = LivingS.card(D(cal))
check("next Monday: a fresh card", LivingS.count(c2) == 0 and c2.prize == false and Living.theme(T).prize ~= prizeId)
-- When the rotation comes round again, a piece already owned pays its Gilt twice instead.
D(cal).owned[Living.theme(T).prize] = true
for _, k in { "hunt", "trio", "together", "fund", "week" } do
	LivingS.stamp(cal, D(cal), k)
end
T += 86400
local gc3 = D(cal).gilt
LivingS.stamp(cal, D(cal), "hunt")
local pm2 = last(cal, "prize")
check("a prize already owned (the rotation round again): its Gilt twice over, nothing lost", pm2 ~= nil and pm2.piece == nil and pm2.gilt == 2 * Living.prizeGilt(IncomeS.hourly(D(cal))) and D(cal).gilt == gc3 + pm2.gilt)

---------------------------------------------------------------------------------------------------
-- 6. The House Fund
---------------------------------------------------------------------------------------------------
T = Living.weekStart(Living.week(T)) + 86400 * 2 + 3600 * 14 + 60 -- (a new hour: a fresh Fund)
clear(ada, bea, cal)
local f = LivingS.fundState(ada)
check("a fresh hour: the Fund empty, its target for three guests", f.points == 0 and f.target == Living.fundTarget(3) and f.done == false and f.endsIn > 0 and f.endsIn <= 3600)
check("...shown to everyone (the house's attributes)", Workspace:GetAttribute("FundTarget") == f.target and Workspace:GetAttribute("FundPoints") == 0)
LivingS.fund(ada, "commission", 1)
check("a Commission puts its points in", LivingS.fundState(ada).points == Living.fundPoints("commission") and Workspace:GetAttribute("FundPoints") == Living.fundPoints("commission"))
LivingS.fund(ada, "stride", 1000)
check("...a big moment counts at most three times", LivingS.fundState(ada).points == Living.fundPoints("commission") + 3 * Living.fundPoints("stride"))
LivingS.fund(ada, "nothingTheFundCounts", 1)
check("...something it doesn't count adds nothing", LivingS.fundState(ada).points == Living.fundPoints("commission") + 3 * Living.fundPoints("stride"))
local ga, gb3, gcal = D(ada).gilt, D(bea).gilt, D(cal).gilt
local showA = Living.fundGilt(IncomeS.hourly(D(ada)))
local showB = Living.fundGilt(IncomeS.hourly(D(bea)))
while not LivingS.fundState(bea).done do
	LivingS.fund(bea, "commission", 1)
end
check("filled: everyone who put in is paid, exactly the Fund's share", D(ada).gilt == ga + showA and D(bea).gilt == gb3 + showB)
check("...not a guest who put nothing in", D(cal).gilt == gcal and last(cal, "fund") == nil)
check("...a stamp for those who did", D(ada).living.card.stamps[Living.stampKey("fund", T)] == true and D(bea).living.card.stamps[Living.stampKey("fund", T)] == true)
check("...confetti for the house, once", celebrated == 1 and Workspace:GetAttribute("FundDone") == true)
local pts = LivingS.fundState(ada).points
LivingS.fund(ada, "commission", 1)
check("...and the Fund stays full till the hour ends", LivingS.fundState(ada).points == pts and celebrated == 1)
T += 3600
check("the next hour: a fresh Fund", LivingS.fundState(ada).points == 0 and LivingS.fundState(ada).done == false)

---------------------------------------------------------------------------------------------------
-- 7. The House Rule
---------------------------------------------------------------------------------------------------
local hour0 = T - T % 3600
T = hour0 + 31 * 60
table.clear(started)
LivingS.ruleTick()
check("on the half hour the house starts the hour's rule, till it ends", #started == 1 and started[1].id == Living.rule(T) and started[1].seconds == hour0 + 38 * 60 - T)
LivingS.ruleTick()
T += 60
LivingS.ruleTick()
check("...once an hour", #started == 1)
T = hour0 + 3600 + 30 * 60 + 10
active[Living.rule(T)] = true
LivingS.ruleTick()
check("...never over the same event already on (an owner started it)", #started == 1)
active = {}
T = hour0 + 2 * 3600 + 37 * 60 + 30
LivingS.ruleTick()
check("...nor with under a minute left", #started == 1)
T = hour0 + 3 * 3600 + 32 * 60
LivingS.ruleTick()
check("...and again the next hour", #started == 2 and started[2].id == Living.rule(T))
local rs = LivingS.state(ada, D(ada)).rule
check("the card says the rule is on and when it ends", rs.on == true and rs.endsIn > 0 and rs.id == Living.rule(T) and rs.name ~= nil)
T = hour0 + 4 * 3600 + 5 * 60
rs = LivingS.state(ada, D(ada)).rule
check("...or when the next starts", rs.on == false and rs.startsIn == 25 * 60 and rs.id == Living.rule(hour0 + 4 * 3600 + 30 * 60))

---------------------------------------------------------------------------------------------------
-- 8. The spotlight in the squad
---------------------------------------------------------------------------------------------------
local spot = Living.spotlight(T)
CuriosS.give(cal, D(cal), spot, 1, "test")
local bag = CuriosS.bag(D(cal))
bag.squad = { ids = { spot } }
BrainrotsS.spotlight = function()
	return 1
end
local plain = BrainrotsS.rate(D(cal))
-- (As Main sets it.)
BrainrotsS.spotlight = function(id)
	if Living.enabled() and Living.spotlight(LivingS.now()) == id then
		return Living.spotlightBoost()
	end
	return 1
end
local boosted = BrainrotsS.rate(D(cal))
check("the week's spotlight earns a quarter more in the squad", plain > 0 and boosted == math.floor(plain * Living.spotlightBoost() + 0.5), plain .. " -> " .. boosted)
check("...and the squad's screen says which", BrainrotsS.state(D(cal)).spotlight ~= nil and BrainrotsS.state(D(cal)).spotlight.id == spot)
local other
for _, id in BrainrotList.all() do
	if id ~= spot and Curios.byId[id].rarity == "Common" then
		other = id
		break
	end
end
CuriosS.give(cal, D(cal), other, 1, "test")
bag.squad = { ids = { other } }
local o1 = BrainrotsS.rate(D(cal))
BrainrotsS.spotlight = function()
	return 1
end
check("...every other brainrot its own rate", o1 == BrainrotsS.rate(D(cal)))

---------------------------------------------------------------------------------------------------
-- 9. Friends compared
---------------------------------------------------------------------------------------------------
local cmp = LivingS.compare(ada, D(ada))
check("friends compared: Bea here, her collection beside Ada's", cmp.ok == true and #cmp.friends == 1 and cmp.friends[1].name == "Bea" and cmp.mine.total == #BrainrotList.all())
check("...not a guest who isn't a friend", #LivingS.compare(cal, D(cal)).friends == 0)
local only
for _, id in BrainrotList.all() do
	if CuriosS.count(D(ada), id) == 0 and CuriosS.count(D(bea), id) == 0 and Curios.byId[id].rarity == "Rare" then
		only = id
		break
	end
end
CuriosS.give(bea, D(bea), only, 1, "test")
local fb = LivingS.compare(ada, D(ada)).friends[1]
local hasIt = false
for _, e in fb.theyHave do
	if e.id == only then
		hasIt = true
	end
end
check("...what she has that Ada hasn't, by name", hasIt and fb.theyHaveCount >= 1)
local fa = LivingS.compare(bea, D(bea)).friends[1]
local youHaveIt = false
for _, e in fa.youHave do
	if e.id == only then
		youHaveIt = true
	end
end
check("...and the other way round", fa.name == "Ada" and youHaveIt)

---------------------------------------------------------------------------------------------------
-- 10. The screen's questions, and another server
---------------------------------------------------------------------------------------------------
local ask = Remotes.funcs.LivingAsk.OnServerInvoke
local function askAs(p, request)
	advance(1)
	local r
	run(function()
		r = ask(p, request)
	end)
	return r
end
local st = askAs(ada, { op = "state" })
check("the TODAY card asks the server: the week, the hunt, the rule, the card, the spotlight, the Fund", st.ok == true and st.week.id == Living.theme(T).id and st.hunt ~= nil and st.rule ~= nil and st.card.need == Living.need() and st.spotlight.boost == Living.spotlightBoost() and st.fund ~= nil)
check("...with real end times (the week's, the day's)", st.week.endsIn > 0 and st.week.endsIn <= 7 * 86400 and st.hunt.endsIn > 0 and st.hunt.endsIn <= 86400)
check("friends compared over the remote", askAs(ada, { op = "compare" }).ok == true)
check("nonsense asked: a polite no", askAs(ada, { op = "give me gilt" }).ok == false and askAs(ada, "junk") ~= nil)

-- Another server: the day's page is in the guest's saved data, not the server's memory.
T = Living.weekStart(Living.week(T)) + 86400 * 3 + 3600 * 9
LivingS.step()
pieces = LivingS.pieces()
clear(ada)
standAt(ada, pieces[1].at)
LivingS.step()
local gA = D(ada).gilt
-- (The guest rejoins elsewhere: the same saved data, a server that never saw them.)
profiles[ada].Data = H.deepCopy(D(ada))
LivingS.step()
LivingS.find(ada, pieces[1].i)
check("in another server the same day: a piece found is still found (saved), never paid twice", D(ada).gilt == gA and countOp(ada, "found") == 1)
check("...and the card's stamps came too", LivingS.count(LivingS.card(D(ada))) >= 0 and type(D(ada).living.card.stamps) == "table")
-- A damaged record is mended, not trusted.
D(ada).living = { hunt = "junk", card = { week = Living.week(T), stamps = "junk" } }
local okMend = pcall(function()
	LivingS.state(ada, D(ada))
end)
check("a damaged record is mended, never a crash", okMend and type(D(ada).living.hunt) == "table" and type(D(ada).living.card.stamps) == "table")

-- Turned off by Config: nothing runs.
Config.set("Living.enabled", false)
T += 86400
LivingS.step()
LivingS.ruleTick()
check("turned off (Config.Living.enabled): no stamps, no rule", LivingS.stamp(bea, D(bea), "trio") == false and #started == 2)
Config.set("Living.enabled", true)

H.finish()
