--!nocheck
-- (Build 145) Friends across servers, under Lune in the house's test harness.
--   Gifts between friends (server/FriendMail): a free gift a day to each of up to five friends who
--   play here, checked by the server (a Roblox friend, a mailbox, an account a week old); it waits
--   in the friend's mailbox until they're in the house (in another server at once, through
--   MessagingService, or when they next arrive) and is paid from their own earning; ten opened a
--   day at most, the rest kept, never lost; the sender told when it's opened; a damaged page mended;
--   the store failing; the owner's switch.
--   The Circle's week together (server/CircleService): living-house points, a goal filled from
--   several servers, paid once to each member who put in their share, and only them.
--
-- Usage (from the repo root):  rojo sourcemap default.project.json -o sourcemap.json
--                              lune run tests/friendmail.luau

local H = require("./harness")
local check, run, advance = H.check, H.run, H.advance
local module, profiles = H.module, H.profiles

local Config = module("ReplicatedStorage", "Shared", "Config")
local Circle = module("ReplicatedStorage", "Shared", "Circle")
local Rival = module("ReplicatedStorage", "Shared", "Rival")
local FriendMail = module("ServerScriptService", "Server", "FriendMail")
local CircleService = module("ServerScriptService", "Server", "CircleService")
local IncomeS = module("ServerScriptService", "Server", "Income")

local cfg = Config.data.FriendMail
local STORE = cfg.storeName

local T = 20440 * 86400 + 12 * 3600
FriendMail.now = function()
	return T
end
local function nextDay()
	T += 86400
end

-- Roblox's friends lists (the server asks Roblox; here, a table, read afresh after each change).
local lists = {}
local friendsOf = setmetatable({}, {
	__index = lists,
	__newindex = function(_, k, v)
		lists[k] = v
		FriendMail.forget()
	end,
})
FriendMail.friendsOf = function(player)
	local out = {}
	for _, id in friendsOf[player.UserId] or {} do
		table.insert(out, { userId = id, name = "Friend " .. id, online = true })
	end
	return out
end
local ages = {}
FriendMail.accountAge = function(player)
	return ages[player.UserId] or 400
end
-- Another server: a word published there arrives here (the harness's MessagingService).
local words = {}
FriendMail.publish = function(message)
	table.insert(words, message)
	local fn = H.subscriptions.MaisonFriendMail
	if fn then
		fn({ Data = message, Sent = T })
	end
end

run(FriendMail.start)
advance(0.1)

local function D(p)
	return profiles[p].Data
end
local function box(id)
	local store = H.dataStores[STORE] or {}
	return store[tostring(id)]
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
local function last(p, op)
	for k = #p.inbox, 1, -1 do
		if p.inbox[k].op == op then
			return p.inbox[k]
		end
	end
	return nil
end
local function events(name)
	local n = 0
	for _, e in H.customEvents do
		if e.name == name then
			n += 1
		end
	end
	return n
end
local function leave(p)
	p.Parent = nil
	H.services.Players.PlayerRemoving:Fire(p)
	advance(0.1)
end

---------------------------------------------------------------------------------------------------
-- 1. A mailbox on arrival, and who plays here
---------------------------------------------------------------------------------------------------
local ava = H.guest("Ava", 901)
advance(0.1)
check("a guest's mailbox is made the first time they arrive (that's how the house knows they play here)", box(901) ~= nil and box(901).name ~= nil and #box(901).mail == 0)

-- Bea plays here too, then leaves (to another server, say).
local bea = H.guest("Bea", 902)
advance(0.1)
leave(bea)
friendsOf[901] = { 902, 903 } -- Cal (903) has never been to the house
local v = FriendMail.view(ava, D(ava))
check("the Friends tab lists friends who play here, and only them", #v.friends == 1 and v.friends[1].userId == 902 and v.left == cfg.sendDaily)
check("...and shows the gift's worth from the guest's own earning", v.gift == IncomeS.hours(D(ava), cfg.giftHours, cfg.giftFloor) and v.gift >= cfg.giftFloor)

---------------------------------------------------------------------------------------------------
-- 2. Sending
---------------------------------------------------------------------------------------------------
local r = FriendMail.send(ava, D(ava), 902)
check("a gift to a friend who plays here goes into their mailbox", r.ok == true and #box(902).mail == 1 and box(902).mail[1].from == 901)
check("...a word goes to wherever they are", #words >= 1 and words[#words].to == 902)
check("...and it's logged (Friend gift sent)", events("Friend gift sent") == 1)
check("one gift a friend a day", FriendMail.send(ava, D(ava), 902).ok == false and #box(902).mail == 1)
check("a friend who has never been here can't be sent one (invite them first)", (function()
	local x = FriendMail.send(ava, D(ava), 903)
	return x.ok == false and string.find(x.why, "Invite", 1, true) ~= nil and box(903) == nil
end)())
check("...and that try doesn't use up one of the day's gifts", FriendMail.view(ava, D(ava)).left == cfg.sendDaily - 1)
check("someone who isn't a friend on Roblox can't be sent one, whatever the screen says", FriendMail.send(ava, D(ava), 777).ok == false)
check("nor can a guest send one to themselves", FriendMail.send(ava, D(ava), 901).ok == false)
local young = H.guest("Young", 904)
advance(0.1)
ages[904] = 2
friendsOf[904] = { 901 }
check("an account under a week old can't send gifts (no farming with new accounts)", FriendMail.send(young, D(young), 901).ok == false and #box(901).mail == 0)

-- Five a day.
local many = {}
for i = 1, 7 do
	local f = H.guest("Pal" .. i, 910 + i)
	advance(0.05)
	leave(f)
	table.insert(many, 910 + i)
end
local dee = H.guest("Dee", 905)
advance(0.1)
friendsOf[905] = many
local sent = 0
for _, id in many do
	if FriendMail.send(dee, D(dee), id).ok then
		sent += 1
	end
end
check("five gifts a day at most", sent == cfg.sendDaily and FriendMail.view(dee, D(dee)).left == 0)
nextDay()
check("...and five more the next day", FriendMail.view(dee, D(dee)).left == cfg.sendDaily and FriendMail.send(dee, D(dee), many[1]).ok == true)

---------------------------------------------------------------------------------------------------
-- 3. Receiving: when they arrive, and at once in another server
---------------------------------------------------------------------------------------------------
local before = D(ava).gilt
bea = H.guest("Bea", 902)
advance(0.2)
check("Bea arrives: Ava's gift waits for her and is opened", #box(902).mail == 0 and countOp(bea, "giftIn") == 1 and last(bea, "giftIn").from == 901)
local beaGift = last(bea, "giftIn").gilt
check("...paid from Bea's own earning, by the server", beaGift == IncomeS.hours(D(bea), cfg.giftHours, cfg.giftFloor) and beaGift > 0)
check("...she can send one back", last(bea, "giftIn").canReturn == true)
check("...it's logged (Friend gift opened)", events("Friend gift opened") >= 1)
check("...and Ava is told it was opened", last(ava, "giftOpened") ~= nil and last(ava, "giftOpened").name == "Bea")
check("Ava's own Gilt isn't touched by sending", D(ava).gilt == before)

-- Bea sends one back while both are in the house: Ava opens it at once.
friendsOf[902] = { 901 }
local r2 = FriendMail.send(bea, D(bea), 901)
advance(0.2)
check("a gift to a friend in the same server is opened at once", r2.ok and countOp(ava, "giftIn") == 1 and #box(901).mail == 0)

-- A friend in another server: the word reaches the server they're in.
leave(ava)
local before2 = countOp(ava, "giftIn")
-- (Ava is now "elsewhere": a gift waits until she's back.)
friendsOf[905] = { 901 }
nextDay()
FriendMail.send(dee, D(dee), 901)
advance(0.2)
check("a friend who isn't in this server: the gift waits in their mailbox", #box(901).mail == 1 and countOp(ava, "giftIn") == before2)
ava = H.guest("Ava", 901)
advance(0.2)
check("...and is opened when they arrive", #box(901).mail == 0 and countOp(ava, "giftIn") == 1)

-- A word from another server (MessagingService) opens what's waiting for a guest here.
local store = H.dataStores[STORE]
store["901"].mail = { { from = 999, name = "Far Friend", day = math.floor(T / 86400), at = T } }
H.subscriptions.MaisonFriendMail({ Data = { to = 901 }, Sent = T })
advance(0.2)
check("a word from another server: the gift is opened at once, in the server the guest is in", #box(901).mail == 0 and last(ava, "giftIn").name == "Far Friend")

---------------------------------------------------------------------------------------------------
-- 4. Ten a day opened; the rest wait (never lost)
---------------------------------------------------------------------------------------------------
local eve = H.guest("Eve", 906)
advance(0.1)
leave(eve)
local mail = {}
for i = 1, 14 do
	table.insert(mail, { from = 1000 + i, name = "Pal " .. i, day = math.floor(T / 86400), at = T })
end
store["906"].mail = mail
eve = H.guest("Eve", 906)
advance(0.2)
check("ten gifts opened a day at most; the other four wait", countOp(eve, "giftIn") == cfg.receiveDaily and #box(906).mail == 4 and last(eve, "giftIn").waiting == 4)
check("...nothing more opens today, however often the post is looked at", #FriendMail.collect(eve, D(eve)) == 0 and #box(906).mail == 4)
nextDay()
FriendMail.collect(eve, D(eve))
check("...and the next day they're opened", countOp(eve, "giftIn") == cfg.receiveDaily + 4 and #box(906).mail == 0)
-- The mailbox keeps the newest `keep`.
leave(eve)
local lots = {}
for i = 1, cfg.keep do
	table.insert(lots, { from = 2000 + i, name = "x", day = 1, at = 0 })
end
store["906"].mail = lots
friendsOf[905] = { 906 }
nextDay()
FriendMail.send(dee, D(dee), 906)
check("a full mailbox keeps the newest gifts", #box(906).mail == cfg.keep and box(906).mail[cfg.keep].from == 905)

---------------------------------------------------------------------------------------------------
-- 5. Damage, failure and the switch
---------------------------------------------------------------------------------------------------
D(dee).friendMail = { day = "x", sent = { "a", -3, 906, 906, 2.5 }, opened = -9, given = 1 / 0, got = {} }
local p = FriendMail.page(D(dee))
check("a damaged page is mended (a new day, counts made sane)", type(p.day) == "number" and #p.sent == 0 and p.opened == 0 and p.given == 0 and p.got == 0)
store["906"] = { seen = "x", mail = { "junk", { from = 5 }, { from = 6, day = 1, name = string.rep("n", 200) } } }
local rx = FriendMail.send(dee, D(dee), 906)
check("a damaged mailbox is mended when written", rx.ok == true and #box(906).mail == 2 and #box(906).mail[1].name <= 40)
friendsOf[905] = { 902 }
H.storeFault = function(name)
	return name == STORE
end
local rf = FriendMail.send(dee, D(dee), 902)
check("the store failing: the gift isn't sent, and isn't counted", rf.ok == false and not table.find(D(dee).friendMail.sent, 902))
H.storeFault = nil
Config.set("FriendMail.enabled", false)
check("turned off (Config.FriendMail.enabled): nothing sent, nothing opened, nothing listed", FriendMail.send(dee, D(dee), 902).ok == false and #FriendMail.collect(bea, D(bea)) == 0 and #FriendMail.view(dee, D(dee)).friends == 0)
Config.set("FriendMail.enabled", true)

---------------------------------------------------------------------------------------------------
-- 6. The Circle's week together
---------------------------------------------------------------------------------------------------
local cc = Config.data.Circles
check("the living house counts for a Circle: a hunt piece, a card stamp, a House Fund, a day's visit", Circle.points("hunt") == cc.huntPoints and Circle.points("stamp") == cc.stampPoints and Circle.points("fund") == cc.fundPoints and Circle.points("visit") == cc.visitPoints and cc.huntPoints > 0)
local week = Rival.week()
local rec = { id = "c1", adjective = 1, noun = 1, emblem = 1, colour = 1, host = 921, created = 0, members = {
	["921"] = { name = "Host", week = week, points = 0 },
	["922"] = { name = "Elsewhere", week = week, points = 0 },
	["923"] = { name = "Quiet", week = week, points = 0 },
} }
local g = CircleService.goal(rec, week)
check("an empty week: the goal is its share for two members, not filled", g.points == 0 and g.target == cc.goalPerMember * 2 and g.met == false)
rec.members["921"].points = cc.goalPerMember * 2
g = CircleService.goal(rec, week)
check("nobody fills a Circle's week alone", g.met == false and g.active == 1)
rec.members["922"].points = cc.goalActiveMin
rec.members["923"].points = cc.goalActiveMin - 1
g = CircleService.goal(rec, week)
check("a quiet member (under the share) doesn't raise the goal; two who put in theirs fill it", g.active == 2 and g.target == cc.goalPerMember * 2 and g.met == true)
rec.members["923"].points = cc.goalActiveMin
check("another member putting in their share raises the goal by one share", CircleService.goal(rec, week).target == cc.goalPerMember * 3)

-- Across servers: the record is the Circles' DataStore; Host is here, Elsewhere in another server.
rec.members["921"].points = 0
rec.members["922"].points = 0
rec.members["923"].points = 0
local cstore = H.dataStores[cc.storeName] or {}
H.dataStores[cc.storeName] = cstore
local host = H.guest("Host", 921)
local quiet = H.guest("Quiet", 923)
advance(0.1)
D(host).circle = { id = "c1", week = week, points = 0 }
D(quiet).circle = { id = "c1", week = week, points = 0 }
cstore["circle:c1"] = H.deepCopy(rec)
local paidBefore = D(host).gilt
for _ = 1, 30 do
	CircleService.add(host, "stamp")
end
advance(0.2)
local hostPoints = D(host).circle.points
check("points from the living house go to the member's week and the Circle's record", hostPoints == 30 * cc.stampPoints and cstore["circle:c1"].members["921"].points == hostPoints)
check("not filled yet: only one member has put in their share", D(host).circle.goalWeek ~= week and D(host).gilt == paidBefore)
-- Elsewhere puts points in from another server (straight into the record).
cstore["circle:c1"].members["922"] = { name = "Elsewhere", week = week, points = cc.goalPerMember * 2 }
CircleService.refreshGoals()
advance(0.1)
local hostPaid = D(host).gilt - paidBefore
check("filled with points from another server: the member here is paid", D(host).circle.goalWeek == week and hostPaid == IncomeS.hours(D(host), cc.goalHours, cc.goalFloor))
check("...and it's logged (Circle goal met)", events("Circle goal met") == 1)
check("...the quiet member who didn't put in their share isn't paid", D(quiet).circle.goalWeek ~= week)
CircleService.refreshGoals()
CircleService.add(host, "hunt")
advance(0.2)
check("...and the week is paid once", D(host).gilt - paidBefore == hostPaid + 0 and events("Circle goal met") == 1)
for _ = 1, 6 do
	CircleService.add(quiet, "hunt")
end
advance(0.2)
check("the quiet member puts in their share: now they're paid too (the goal grew by a share, and it's still filled)", D(quiet).circle.goalWeek == week and events("Circle goal met") == 2)
local gv = CircleService.goalView(host, D(host))
check("what the screens are told: the Circle, its points against the goal, the guest's own share, paid", gv and gv.met == true and gv.paid == true and gv.mine == hostPoints + cc.huntPoints and gv.target == CircleService.goal(cstore["circle:c1"], week).target and gv.endsIn > 0 and gv.endsIn <= 7 * 86400)

---------------------------------------------------------------------------------------------------
-- 7. Where a Circle's living-house points come from (as Main wires them)
---------------------------------------------------------------------------------------------------
local LivingS = module("ServerScriptService", "Server", "LivingHouse")
local Regulars = module("ServerScriptService", "Server", "Regulars")
local got = {}
LivingS.circle = function(player, source)
	table.insert(got, { player = player, source = source })
end
Regulars.visited = function(player)
	table.insert(got, { player = player, source = "visit" })
end
local ivy = H.guest("Ivy", 931)
advance(0.1)
local function from(source)
	local c = 0
	for _, e in got do
		if e.player == ivy and e.source == source then
			c += 1
		end
	end
	return c
end
LivingS.stamp(ivy, D(ivy), "trio")
LivingS.stamp(ivy, D(ivy), "trio")
advance(0.1)
check("a stamp on the week's card counts for the guest's Circle, once (as the stamp is once)", from("stamp") == 1)
Regulars.visit(ivy, D(ivy))
advance(0.1)
Regulars.visit(ivy, D(ivy))
advance(0.1)
check("the first visit of a day counts, once", from("visit") == 1)

---------------------------------------------------------------------------------------------------
-- 8. A slow store: the Friends tab doesn't wait on it, and nothing is counted twice or lost
---------------------------------------------------------------------------------------------------
local slow, reads, failing = false, 0, false
H.storeFault = function(name)
	if name ~= STORE then
		return false
	end
	reads += 1
	if slow then
		H.task.wait(0.5)
	end
	return failing
end
local jo = H.guest("Jo", 941)
local kit = H.guest("Kit", 942)
local lou = H.guest("Lou", 943)
advance(0.2)
leave(kit)
leave(lou)
slow = true
friendsOf[941] = { 942, 943 }
local vj
run(function()
	vj = FriendMail.view(jo, D(jo))
end)
advance(0.01)
check("the Friends tab doesn't wait on the store: it says it's looking, and asks in the background", vj ~= nil and vj.looking == true and #vj.friends == 0)
advance(2)
check("...the screen is told when the looking is done, and the tab lists them", last(jo, "giftsReady") ~= nil and #FriendMail.view(jo, D(jo)).friends == 2)
-- A send that waits on the store, while the page is read again meanwhile (as the post's round does).
local rj
run(function()
	rj = FriendMail.send(jo, D(jo), 942)
end)
advance(0.1)
FriendMail.page(D(jo))
advance(1)
check("a send that waits on the store isn't lost when the page is read meanwhile", rj and rj.ok == true and D(jo).friendMail.given == 1 and table.find(D(jo).friendMail.sent, 942) ~= nil)
-- Two openings at once (a word from another server, and the post's round): never past the day's ten.
local mail14 = {}
for i = 1, 14 do
	table.insert(mail14, { from = 3000 + i, name = "Pal", day = math.floor(T / 86400), at = T })
end
H.dataStores[STORE]["941"].mail = mail14
local before3 = countOp(jo, "giftIn")
run(function()
	FriendMail.collect(jo, D(jo))
end)
run(function()
	FriendMail.collect(jo, D(jo))
end)
advance(3)
check("two openings at once: ten opened, never more, the rest kept", countOp(jo, "giftIn") - before3 == cfg.receiveDaily and D(jo).friendMail.opened == cfg.receiveDaily and #box(941).mail == 4)
-- The store failing while looking: asked once, not again at once (no endless asking).
slow, failing = false, true
FriendMail.forget()
local m = H.guest("Mo", 944)
advance(0.2)
friendsOf[944] = { 942, 943 }
local r0 = reads
FriendMail.view(m, D(m))
advance(0.5)
local r1 = reads
FriendMail.view(m, D(m))
FriendMail.view(m, D(m))
advance(0.5)
check("the store failing while looking: the tab still opens, and the store isn't asked again at once", r1 > r0 and reads == r1 and FriendMail.view(m, D(m)).looking == false)
failing = false
H.storeFault = nil

H.finish()
