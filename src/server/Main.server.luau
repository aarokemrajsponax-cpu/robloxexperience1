--!strict
-- Maison Noir: server boot. Guests come first: nobody spawns until the house is built, and then
-- everyone is placed where they belong. Every other part of the house starts on its own, so a
-- part that fails (a Roblox service unavailable in Studio, say) is reported and never stops
-- anyone from walking in.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

-- Before anything else: Roblox must not spawn anyone by itself. (In Studio the Baseplate
-- template's SpawnLocation sits in the middle of the Foyer, just behind the front doors.)
Players.CharacterAutoLoads = false
for _, name in { "Baseplate", "SpawnLocation" } do
	local item = Workspace:FindFirstChild(name)
	if item and item:IsA("BasePart") then
		item:Destroy()
	end
end

local Names = require(ReplicatedStorage.Shared.Names)
local Build = require(ReplicatedStorage.Shared.Build)
print(string.format("[Maison] %s (server)", Build.label))

local failed: { string } = {}
local bootStarted = os.clock()
-- Runs one part of the house's start; a failure is reported (with where it happened) and the
-- rest of the house carries on. The step under way is published (MaisonBoot), and any step that
-- takes a while says so in Output, so a slow start can always be pinned on its cause.
local function boot(name: string, fn: () -> ())
	local message = ""
	local began = os.clock()
	Workspace:SetAttribute("MaisonBoot", name)
	local ok = xpcall(fn, function(e: any)
		message = debug.traceback(tostring(e))
	end)
	local took = os.clock() - began
	if took > 1 then
		print(string.format("[Maison] %s took %.1f s (%.1f s since the server started).", name, took, os.clock() - bootStarted))
	end
	if not ok then
		table.insert(failed, name)
		warn(string.format("[Maison] %s didn't start: %s", name, message))
	end
end

local Remotes = require(ReplicatedStorage.Shared.Remotes)
Remotes.event("Guest") -- creates every remote before any client asks for one

-- The owner sees anything that breaks on the server, on their own screen (ErrorNotice): a
-- screenshot is then enough to say what went wrong. (Listening from the very start, so a problem
-- while the house is still being built shows too.)
do
	local LogService = game:GetService("LogService")
	local RunService = game:GetService("RunService")
	local errors = Remotes.event("Errors")
	local sent = 0
	local window = os.clock()
	LogService.MessageOut:Connect(function(message: string, kind: Enum.MessageType)
		local important = kind == Enum.MessageType.MessageError or (kind == Enum.MessageType.MessageWarning and string.find(message, "[Maison]", 1, true) ~= nil)
		if not important then
			return
		end
		if os.clock() - window > 10 then
			window = os.clock()
			sent = 0
		end
		sent += 1
		if sent > 6 then
			return
		end
		for _, p in Players:GetPlayers() do
			if RunService:IsStudio() or p:GetAttribute("MaisonAdmin") == true then
				pcall(function()
					errors:FireClient(p, "Server: " .. message)
				end)
			end
		end
	end)
end

-- The dashboard's Configs load while the house builds (nobody waits for one, then the other).
local LiveConfig = require(script.Parent.LiveConfig)
local configsLoaded: (number) -> () = function() end
boot("Live Configs", function()
	configsLoaded = LiveConfig.begin()
end)

-- The house goes up in one piece, in about a second, and guests spawn straight after; the last
-- polish (the flicker fix) finishes a moment later while they look around.
local World = require(script.Parent.World.Build)
local maison: Instance = Workspace
local began = os.clock()
boot("The house", function()
	maison = World.run({ polishLater = true })
end)
print(string.format("[Maison] The house stands (%.1f s).", os.clock() - began))
Workspace:SetAttribute("MaisonReady", true)

-- Guests next, before anything else can go wrong: characters, placing, the welcome.
local Guests = require(script.Parent.Guests)
boot("Guests", Guests.start)
boot("Live Configs", function()
	configsLoaded(3)
end)

-- Seats everywhere (the sofas, the loungers, your Suite's furniture).
boot("Seating", require(script.Parent.Seating).start)

-- The Vault's door (it opens as you come near) and the lift between the Suite and the Vault.
local VaultAccess = require(script.Parent.VaultAccess)
VaultAccess.sealed = true
boot("The Vault door and the lift", VaultAccess.start)

local Season = require(script.Parent.Season)
Season.dress = require(script.Parent.World.SeasonDress).apply
boot("Seasons", Season.start)

local Dialogue = require(script.Parent.Dialogue)
boot("Dialogue", Dialogue.start)

-- A Private Evening (a private server): records off, the host arranges the Ballroom.
boot("Private Evening", require(script.Parent.Private).publish)

-- Notifications (Open Cloud; the key lives in the experience's secrets).
local Notify = require(script.Parent.Notify)
boot("Notifications", Notify.start)

-- Circles: the week's top Circles on the boards, the crest on nameplates.
local CircleService = require(script.Parent.CircleService)

local staffFolder = Instance.new("Folder")
staffFolder.Name = "Staff"
staffFolder.Parent = maison
local Concierge = require(script.Parent.Staff.Concierge)
local Doorman = require(script.Parent.Staff.Doorman)
local Tailor = require(script.Parent.Staff.Tailor)
local Archivist = require(script.Parent.Staff.Archivist)
local Pianist = require(script.Parent.Staff.Pianist)
task.spawn(Archivist.spawn, staffFolder)
task.spawn(Concierge.spawn, staffFolder)
task.spawn(Doorman.spawn, staffFolder)
task.spawn(Tailor.spawn, staffFolder)
task.spawn(Pianist.spawn, staffFolder)

local Analytics = require(script.Parent.Analytics)
-- (Build 93) The first-session funnel's later steps are for guests in their first week only.
Analytics.isNew = function(player)
	local data = require(script.Parent.Profiles).get(player)
	local first = if data then tonumber(data.firstVisit) or 0 else 0
	return first > 0 and os.time() - first <= 7 * 86400
end
-- (Build 141) Where each guest's onboarding funnel is kept: their saved data.
Analytics.data = function(player)
	return require(script.Parent.Profiles).get(player)
end
boot("Analytics", Analytics.start)
-- Trend Watch (the owner's LIVE OPERATIONS page): the house's own counts of what guests do, from
-- every server, and the owner's ideas. No outside trend source.
boot("Trend Watch", function()
	local TrendWatch = require(script.Parent.TrendWatch)
	Analytics.observed = TrendWatch.event
	require(script.Parent.Collection).observed = TrendWatch.did
	TrendWatch.start()
end)

local Boards = require(script.Parent.Boards)
local Memory = require(script.Parent.Memory)
boot("Boards", Boards.start)

local LedgerService = require(script.Parent.LedgerService)
local Collection = require(script.Parent.Collection)
-- Levels, the Badge Book and the Gem Shop.
local Achievements = require(script.Parent.Achievements)
local Progress = require(script.Parent.Progress)
local GemShop = require(script.Parent.GemShop)
local GiltService = require(script.Parent.Gilt)
local CuriosService = require(script.Parent.Curios)
local LevelsShared = require(ReplicatedStorage.Shared.Levels)
local ConfigData = require(ReplicatedStorage.Shared.Config).data
local SoireeService = require(script.Parent.SoireeService)
SoireeService.notice = function(player, title, line)
	Remotes.event("Shop"):FireClient(player, { op = "notice", title = title, line = line })
end
SoireeService.board = Boards.setSoiree
-- (Build 92) A House Trophy earned at one of the house's games: said to the guest, and their
-- Suite's furnishing list shows it as theirs (shared/Trophies).
Achievements.trophyEarned = function(player, t)
	require(script.Parent.Shop).trophy(player, t)
end
boot("The Soirée", SoireeService.start)

local TableService = require(script.Parent.TableService)
TableService.say = function(player, line)
	Concierge.line(player, line, 3)
end
Concierge.isSeated = TableService.isSeated
-- Every room is open to everyone now (the Executive Suite's invitation is checked at its lift).
Concierge.canEnter = function(_player, _room)
	return true
end
Concierge.needsTour = function(player)
	local data = require(script.Parent.Profiles).get(player)
	return data ~= nil and require(script.Parent.Guests).needsGuide(data)
end
-- (Build 102) The house tour is never started by itself: it's the HOUSE TOUR key's, by choice.
Concierge.autoTour = function(_player)
	return false
end
Concierge.toured = function(player)
	local data = require(script.Parent.Profiles).get(player)
	if data and type(data.flags) == "table" then
		data.flags.toured = true
	end
end
Concierge.openHowTo = function(player)
	Remotes.event("Guest"):FireClient(player, { op = "howto" })
end
Concierge.openDirectory = function(player)
	Remotes.event("Guest"):FireClient(player, { op = "directory" })
end
Concierge.inviteToLibrary = function(player)
	Remotes.event("Guest"):FireClient(player, { op = "inviteLibrary" })
end
boot("Tables", TableService.start)

local DuelService = require(script.Parent.DuelService)
DuelService.say = function(player, line)
	Concierge.line(player, line, 3)
end
local BallroomService = require(script.Parent.BallroomService)
-- Lights Out on the dance floor (Build 81): party games, not sorting (Config.Ballroom.floor).
local FloorShow = require(script.Parent.FloorShow)
do
	-- (Anyone playing tonight's show is as good as seated: nothing else takes them meanwhile.)
	local sortingSeated = BallroomService.isSeated
	BallroomService.isSeated = function(player: Player): boolean
		return sortingSeated(player) or FloorShow.isSeated(player)
	end
end
boot("The Library", function()
	DuelService.start(function(player)
		return TableService.isSeated(player) or BallroomService.isSeated(player)
	end)
end)
BallroomService.say = function(player, line)
	Concierge.line(player, line, 4)
end
boot("The Grand Ballroom", function()
	if ConfigData.Ballroom.floor and ConfigData.Ballroom.floor.enabled == true then
		FloorShow.isBusy = function(player: Player): boolean
			local inside = false
			pcall(function()
				-- (Build 94: Lights Out is played in the Grand Ballroom: being there isn't busy.)
				local at = require(script.Parent.Attractions).inside(player)
				inside = at ~= nil and at ~= "gala"
			end)
			return TableService.isSeated(player) or DuelService.isSeated(player) or inside
		end
		FloorShow.start()
	else
		BallroomService.start(function(player)
			return TableService.isSeated(player) or DuelService.isSeated(player)
		end)
	end
end)
TableService.isBusy = function(player)
	return DuelService.isSeated(player) or BallroomService.isSeated(player)
end
Concierge.isSeated = function(player)
	return TableService.isSeated(player) or DuelService.isSeated(player) or BallroomService.isSeated(player)
end
VaultAccess.isSeated = Concierge.isSeated
-- Lights Out records: Last Lamps, top-five finishes and Keys (only evenings with enough real
-- guests count), and the weekly board of points.
BallroomService.onFinished = function(player, place, keys, counted)
	if place == 1 then
		Memory.highlight(player, "you kept the last lamp in the Grand Ballroom")
	end
	LedgerService.add(player, "ballroom", place)
	if counted then
		SoireeService.record(player, "ballroom", { place = place, keys = keys })
	end
	Collection.ballroom(player, place)
	local data = require(script.Parent.Profiles).get(player)
	if not data or not counted then
		return
	end
	CircleService.add(player, "ballroom", require(ReplicatedStorage.Shared.LightsOut).points(place, keys))
	local b = data.ballroom
	b.evenings += 1
	b.keys += keys
	b.bestKeys = math.max(b.bestKeys, keys)
	if place == 1 then
		b.lastLamps += 1
	end
	if place <= 5 then
		b.topFive += 1
	end
	local week = require(ReplicatedStorage.Shared.Rival).week()
	if b.week ~= week then
		b.week = week
		b.weekPoints = 0
	end
	b.weekPoints += require(ReplicatedStorage.Shared.LightsOut).points(place, keys)
	Boards.submit(player, "ballroom", b.weekPoints)
	Progress.give(player, "ballroom")
	if place == 1 then
		Progress.give(player, "lastLamp")
	elseif place <= 5 then
		Progress.give(player, "topFive")
	end
	Achievements.check(player)
end
BallroomService.onResult = function(tableNumber, name, keys)
	Boards.ballroomResult(tableNumber, name, keys)
end
-- The Ballroom's Secret brainrot: La Regina del Ballo, once, for a win against three or more guests.
BallroomService.secret = function(player)
	CuriosService.forEvent(player, "reginaBallo", "reginaBallo")
end
-- The floor show keeps the same records, boards and Secret brainrot as the sorting evening did.
FloorShow.say = BallroomService.say
FloorShow.onFinished = BallroomService.onFinished
FloorShow.onResult = BallroomService.onResult
FloorShow.secret = BallroomService.secret

local Dressing = require(script.Parent.Dressing)
Dressing.crestOf = CircleService.crest
boot("Dressing", Dressing.start)
local Shop = require(script.Parent.Shop)
CircleService.board = Boards.setCircles
local SaluteService = require(script.Parent.SaluteService)
SaluteService.note = Boards.note
SaluteService.benefactor = Dressing.nameplate

-- House controls: the owner's panel (events, spectacle, gifts, announcements).
local AdminService = require(script.Parent.AdminService)
AdminService.salute = SaluteService.play
AdminService.season = Season.force
AdminService.note = Boards.note
AdminService.isSeated = function(player)
	return TableService.isSeated(player) or DuelService.isSeated(player) or BallroomService.isSeated(player)
end
AdminService.award = Achievements.award
AdminService.tally = function(player, stat, n, once)
	local counted = Achievements.tally(player, stat, n, once)
	if stat == "pickups" then
		Progress.give(player, "pickup")
	elseif counted then
		-- (Build 88: XP for what's done all over the house, capped a day.)
		Progress.forStat(player, stat, n)
	end
end
LedgerService.boost = AdminService.ledgerBoost
TableService.mythicLuck = AdminService.mythicLuck
TableService.twist = AdminService.tableTwist
-- Admin Abuse as a show: the owner's avatar for every screen, the realms, the owner's gifts.
local AbuseShow = require(script.Parent.AbuseShow)
-- And its party games in the Foyer: the Gold Tile and the Piñata.
local AbuseParty = require(script.Parent.AbuseParty)
AdminService.showBegan = function(mega: boolean, plan: any, since: number?)
	AbuseShow.began(mega, plan, since)
	AbuseParty.began(mega, since)
end
AdminService.showStopped = function()
	AbuseShow.stopped()
	AbuseParty.stopped()
end
boot("House controls", AdminService.start)
boot("Admin Abuse's show", AbuseShow.start)
boot("Admin Abuse's party", AbuseParty.start)
-- How guests move, watched by the house (server/Integrity): a teleport, a run faster than anyone
-- can, a flight: put back where they were, and nothing found for a moment. Every teleport the
-- house makes itself goes through it; the owner moves however they like.
local Integrity = require(script.Parent.Integrity)
AbuseParty.trusted = Integrity.trusted
Integrity.isOwner = AdminService.isAdmin
Integrity.onCaught = function(player: Player, why: string, _distance: number)
	-- (Noted with refused remote traffic: at most once a minute a guest, for each kind.)
	require(script.Parent.RemoteGuard).reject(player, "movement", why)
end
boot("Movement watch", Integrity.start)
-- The holiday games: trick or treat on Hallows Lane, the turkeys in the Harvest Field, Santa's
-- sleigh to the North Pole, the Great Egg Hunt, and the luck of the Irish at the tables. Each opens
-- for its holiday's days and with its holiday's event.
local Holidays = require(script.Parent.Holidays)
Holidays.eventOn = AdminService.active
Holidays.isSeated = AdminService.isSeated
Holidays.award = Achievements.award
Holidays.tally = function(player, stat, n, once)
	AdminService.tally(player, stat, n, once)
end
AdminService.eventChanged = function(_id, _on)
	Holidays.refresh()
end
AdminService.huntOwned = Holidays.ownsHunt
TableService.mythicLuck = function()
	return math.max(AdminService.mythicLuck(), Holidays.mythicLuck())
end
CuriosService.luck = Holidays.curioLuck
CuriosService.lucky = function(player)
	Achievements.award(player, "luckOfTheIrish")
end
boot("The holiday games", Holidays.start)
-- The Grand Prix: the house's cars on the street, and races round the circuit for Gilt.
local GrandPrixService = require(script.Parent.GrandPrixService)
GrandPrixService.isBusy = AdminService.isSeated
GrandPrixService.onFinish = function(player, place, field)
	AdminService.tally(player, "races", 1)
	if place == 1 then
		AdminService.tally(player, "raceWins", 1)
	end
	if place <= 3 and field >= 2 then
		AdminService.tally(player, "podiums", 1)
	end
	Collection.event(player, "race" :: any, nil, nil, 1)
	if place == 1 then
		Collection.event(player, "raceWin" :: any, nil, nil, 1)
	end
	Analytics.custom(player, "Grand Prix finished", place, { field = field })
end
-- Going straight to a place (How to play's Go keys): never from a table or a seat.
local Travel = require(script.Parent.Travel)
Travel.isBusy = AdminService.isSeated
boot("Travel", Travel.start)
-- The Concierge's way about the house: a guest's record (for what to do next), the places and
-- going straight to one, this build's news (shown once to guests from before it), the settings
-- his answers quote.
Concierge.dataOf = function(player)
	return require(script.Parent.Profiles).get(player)
end
Concierge.placeAt = function(id)
	local p = Travel.places()[id]
	if p then
		return p.name, p.at.Position
	end
	return nil, nil
end
Concierge.travel = Travel.go
-- (The Maison Directory's "Walk me there": the Concierge's gold arrows, from anywhere.)
Travel.showWay = Concierge.showWay
Concierge.newsSeen = function(player)
	local data = require(script.Parent.Profiles).get(player)
	return data == nil or (type(data.flags) == "table" and data.flags.news72 == true)
end
Concierge.markNews = function(player)
	local data = require(script.Parent.Profiles).get(player)
	if data and type(data.flags) == "table" then
		data.flags.news72 = true
	end
end
Concierge.settings = function()
	return ConfigData
end
Concierge.season = function()
	local on = require(ReplicatedStorage.Shared.LiveCalendar).active(os.time())
	if on then
		return on.name, on.line
	end
	return nil, nil
end
boot("The Grand Prix", function()
	GrandPrixService.start(Workspace:FindFirstChild("Maison") or Workspace)
end)
-- Timed laps on both circuits, the racing ranks, and joining the next race from anywhere.
boot("Timed laps", function()
	local TimeTrials = require(script.Parent.TimeTrials)
	local Integrity = require(script.Parent.Integrity)
	TimeTrials.award = Achievements.award
	TimeTrials.tally = function(player, stat, n)
		AdminService.tally(player, stat, n)
	end
	TimeTrials.progress = function(player, kind, n)
		Collection.event(player, kind :: any, nil, nil, n)
	end
	TimeTrials.herald = function(player, feat)
		require(script.Parent.Herald).feat(player, feat :: any)
	end
	TimeTrials.teleport = function(player, cf)
		local character = player.Character
		if not character then
			return false
		end
		pcall(function()
			player:RequestStreamAroundAsync(cf.Position, 4)
		end)
		Integrity.teleport(player, character, cf)
		return true
	end
	TimeTrials.start()
end)
CircleService.changed = function(player)
	Dressing.nameplate(player)
	Shop.push(player)
end
require(script.Parent.Prestige).changed = Dressing.nameplate
boot("Circles", CircleService.start)
Shop.handOver = function(player, from, itemName)
	Concierge.line(player, string.format("A gift for you, from %s: %s.", from, itemName), 4)
end
-- A guest bought a Golden Hour for everyone: the house's own event, with their name on it. A
-- second one bought while the first runs adds its time (nobody's purchase cuts another's short).
Shop.goldenHour = function(buyer, seconds)
	local ends = Workspace:GetAttribute(require(ReplicatedStorage.Shared.HouseEvents).attribute("goldenHour"))
	local left = if type(ends) == "number" then math.max(0, ends - os.time()) else 0
	AdminService.startEvent("goldenHour", left + seconds, Names.of(buyer))
	Remotes.event("Salute"):FireAllClients({ op = "salute", id = "goldenHourGift", by = Names.of(buyer), effects = { "goldLeaf" }, seconds = 10, title = "Golden Hour", line = Names.of(buyer) .. " bought a Golden Hour for everyone: double Gilt for every guest!" })
end
boot("The Boutique", Shop.start)
-- Every Robux purchase: receipts, the purchase ledger, prompts, and the five products. After the
-- Boutique (whose handlers it validates), before Profiles (it listens for arrivals).
local Purchases = require(script.Parent.Purchases)
boot("Purchases", Purchases.start)
-- The Ballroom's Robux (sabotage, opening it early): the Ballroom checks and does each one.
-- (On the dance floor there are no tables to sabotage: nothing is offered, nothing is sold.)
local function floorOn(): boolean
	return ConfigData.Ballroom.floor ~= nil and ConfigData.Ballroom.floor.enabled == true
end
Purchases.Sabotage.can = function(player: Player, kind: string, seat: number): (boolean, string?)
	if floorOn() then
		return false, "Lights Out is on the dance floor now: there's no table to sabotage."
	end
	return BallroomService.canSabotage(player, kind, seat)
end
Purchases.Sabotage.apply = function(player: Player, kind: string, seat: number): (boolean, string?)
	if floorOn() then
		return false, "Lights Out is on the dance floor now: there's no table to sabotage."
	end
	return BallroomService.sabotage(player, kind, seat)
end
Purchases.Sabotage.isClosed = function(): boolean
	return if floorOn() then FloorShow.isClosed() else BallroomService.isClosed()
end
Purchases.Sabotage.open = function(by: string?)
	local ok, why
	if floorOn() then
		ok, why = FloorShow.openNow(by)
	else
		ok, why = BallroomService.openNow(by)
	end
	if ok and by then
		Remotes.event("Salute"):FireAllClients({ op = "salute", id = "ballroomOpened", by = by, effects = {}, seconds = 6, title = "The Grand Ballroom is open", line = by .. " opened the Grand Ballroom for everyone. Lights Out: press Join in the Grand Ballroom." })
	end
	return ok, why
end
Purchases.Sabotage.say = function(player: Player, title: string, line: string)
	require(script.Parent.Purchases.Perks).tell(player, { op = "notice", title = title, line = line })
end
AdminService.openBallroom = function(by: string)
	if floorOn() then
		return FloorShow.openNow(by)
	end
	return BallroomService.openNow(by)
end
BallroomService.requestSabotage = Purchases.Sabotage.request
-- The Grand Prix's Robux (opening it early, the Private Garage): the Grand Prix keeps its hours.
Purchases.Racing.isClosed = GrandPrixService.isClosed
Purchases.Racing.open = function(by: string?)
	local ok, why = GrandPrixService.openNow(by)
	if ok and by then
		Remotes.event("Salute"):FireAllClients({ op = "salute", id = "grandPrixOpened", by = by, effects = {}, seconds = 6, title = "The Grand Prix is open", line = by .. " opened the Grand Prix for everyone. Get in any car on the street and press Race." })
	end
	return ok, why
end
Purchases.Racing.say = function(player: Player, title: string, line: string)
	require(script.Parent.Purchases.Perks).tell(player, { op = "notice", title = title, line = line })
end
GrandPrixService.hasGarage = Purchases.Racing.hasGarage
GrandPrixService.offerGarage = Purchases.Racing.offerGarage
GrandPrixService.requestOpen = Purchases.Racing.openNow
GrandPrixService.openInfo = Purchases.Racing.info
-- The owner's power: closed, it opens now; counting down, the race starts in a few seconds.
AdminService.openGrandPrix = function(by: string): (boolean, string?, string?)
	if GrandPrixService.isClosed() then
		local ok, why = GrandPrixService.openNow(by)
		return ok, why, "The Grand Prix is open."
	end
	local ok, why = GrandPrixService.startNow()
	if ok then
		return true, nil, "The race starts in a few seconds."
	end
	if why == "Nobody has pressed Race yet." then
		return false, "It's open already: get in any car and press Race, then this starts it at once."
	end
	return false, why
end
BallroomService.requestOpen = Purchases.Sabotage.openNow
BallroomService.sabotageInfo = Purchases.Sabotage.info
BallroomService.sabotageOpen = Purchases.Sabotage.any
FloorShow.requestOpen = Purchases.Sabotage.openNow
FloorShow.openOffer = Purchases.Sabotage.openOffer
-- A guest at the Foyer's piano: the Pianist gets up for them, and sits back down after.
Purchases.Piano.onSession = function(playing: boolean)
	Pianist.stepAside(playing)
end
-- The owner plays free (when Config.Piano.ownerFree is on): the owner only.
Purchases.Piano.isOwner = function(player: Player): boolean
	return AdminService.isAdmin(player)
end
-- Trading curios between guests (the curios and Gems themselves start with Purchases).
boot("Guest policies", require(script.Parent.Policy).start)
boot("AFK mode", require(script.Parent.Afk).start)
boot("Trading", require(script.Parent.TradeService).start)
boot("Remote limits", require(script.Parent.RemoteGuard).start)
-- Friends on Roblox in the house together: each may visit the other's Suite, and both earn more
-- Gilt (more with every friend) and XP while they're here. (The guest's own screen is told who's
-- here by Friends; its Friend Booster card says so when a friend arrives.)
local Friends = require(script.Parent.Friends)
local SuiteVisits = require(script.Parent.SuiteVisits)
require(script.Parent.Gilt).friends = Friends.giltBoost
Friends.arrived = function(player: Player, _friend: Player)
	Achievements.award(player, "friendHere")
end
SuiteVisits.isSeated = AdminService.isSeated
require(script.Parent.Seating).suiteData = SuiteVisits.dataFor
Shop.pushed = SuiteVisits.hostChanged
boot("Friends", Friends.start)
boot("Suite visits", SuiteVisits.start)
-- The Vault's and the Suite's displays: featured curios, the arrangement, who may look round a
-- Vault or visit a Suite (Suite visits ask), the Suite's themes, invitations.
boot("The displays", function()
	local Showcase = require(script.Parent.Showcase)
	SuiteVisits.mayVisit = Showcase.mayVisitSuite
	Showcase.suiteChanged = function(_host: Player)
		SuiteVisits.sweep()
	end
	Showcase.invitedTo = function(guest: Player, host: Player)
		Remotes.event("Shop"):FireClient(guest, { op = "notice", title = "An invitation", line = require(ReplicatedStorage.Shared.Names).of(host) .. " invites you to their Suite. The Suites key takes you there." })
	end
	Showcase.start()
end)

-- (Build 102) Private wings and the elevator: every guest's own Suite and Vault, a real copy of
-- each high above the house, and the elevator (5.5 seconds to your own, 6.5 to a friend's) the
-- only way in. The server decides every journey and keeps everyone where they may be.
do
	local Wings = require(script.Parent.Wings)
	Wings.mayVisit = function(host: Player, visitor: Player)
		return SuiteVisits.mayVisit(host, visitor)
	end
	Wings.busy = function(player: Player): string?
		if AdminService.isSeated(player) then
			return "Get up from the table first."
		end
		if type(player:GetAttribute("Attraction")) == "string" then
			return "Leave the attraction first."
		end
		return nil
	end
	Wings.visited = function(visitor: Player, host: Player)
		SuiteVisits.visited(visitor, host)
	end
	Wings.hostChanged = SuiteVisits.setHost
	SuiteVisits.ride = Wings.ride
	SuiteVisits.wingHost = Wings.hostOf
	Guests.suiteAt = function(player: Player): CFrame?
		return Wings.homeSpot(player, "suite")
	end
	Travel.private = function(player: Player, id: string): (boolean?, string?)
		return Wings.ride(player, id, nil)
	end
	AdminService.privatePlace = function(player: Player, name: string): CFrame?
		return Wings.homeSpot(player, name)
	end
	-- (Build 105) A guest's Infinity Pool, in their own wing: built when it's bought, and when they
	-- arrive with it in their record.
	local ProfilesW = require(script.Parent.Profiles)
	Wings.hasPool = function(player: Player): boolean
		local data = ProfilesW.get(player)
		return data ~= nil and data.flags.infinityPool == true
	end
	Shop.poolChanged = Wings.setPool
	ProfilesW.Loaded:Connect(function(player: Player)
		local data = ProfilesW.get(player)
		if data and data.flags.infinityPool == true then
			player:SetAttribute("SuitePool", true)
			Wings.setPool(player)
		end
	end)
	boot("Private wings and the elevator", Wings.start)
end
Archivist.onSpeak = function(player)
	local V = require(ReplicatedStorage.Shared.Voice)
	Dialogue.say(player, V.Archivist.speaker, V.Archivist.kept, nil, nil, 2.5)
	Shop.open(player, "register")
end
Tailor.onSpeak = function(player)
	Dialogue.say(player, require(ReplicatedStorage.Shared.Voice).Tailor.speaker, require(ReplicatedStorage.Shared.Voice).Tailor.time, nil, nil, 2.5)
	Shop.open(player, "boutique")
end
Collection.say = function(player, line)
	Concierge.line(player, line, 4)
end
Collection.notice = function(player, title, line)
	Remotes.event("Shop"):FireClient(player, { op = "notice", title = title, line = line })
end
Collection.announce = function(text)
	Boards.announce(text)
end
Collection.ledger = function(player, source, detail)
	LedgerService.add(player, source, detail)
end
Shop.register = Collection.view
TableService.onRegister = Collection.filed
-- The house remembers: your usual table, and the last thing worth mentioning.
Memory.note = function(text)
	Boards.note(text, false)
end
boot("Memory", Memory.start)
local Social = require(script.Parent.Social)
Social.season = function()
	return Season.current().id
end
boot("Social", Social.start)
-- Friends invited to the house (Roblox's friend referrals): both thanked once, in Gilt.
local Referral = require(script.Parent.Referral)
Referral.notice = function(player, title, line)
	Remotes.event("Shop"):FireClient(player, { op = "notice", title = title, line = line })
end
boot("Friend invitations", Referral.start)
Concierge.usualRoom = Memory.usualRoom
TableService.onRound = function(player, roomId, grade, tableId)
	Collection.round(player, roomId, grade)
	Progress.give(player, "round", grade)
	Achievements.check(player)
	Memory.round(player, tableId)
	if grade == "Flawless" then
		local Rooms = require(ReplicatedStorage.Shared.Rooms)
		Memory.highlight(player, "a Flawless round " .. (if Rooms.get(roomId) then "at " .. Rooms.where(roomId) else "in the house"))
	end
end
TableService.onFiling = function(player, correct)
	if correct then
		LedgerService.add(player, "filing")
		Progress.give(player, "filing")
	end
end

local Rivals = require(script.Parent.Rivals)
Rivals.send = function(player, info)
	Remotes.event("Guest"):FireClient(player, { op = "rival", rival = info })
end
local function rivalsAfter(player: Player?)
	if player then
		Rivals.publish(player, true)
		Rivals.refresh(player)
	end
end
TableService.onNightlyFinished = function(player, percentile)
	rivalsAfter(player)
	-- Notifications: the rival hears if they've been passed; a first Nightly is the moment to ask.
	task.spawn(function()
		local data = require(script.Parent.Profiles).get(player)
		if not data then
			return
		end
		local info = Rivals.info(player)
		Notify.rivalPassed(player, data.rival.userId, info ~= nil and info.ahead)
		if not data.flags.notifyAsked then
			data.flags.notifyAsked = true
			Remotes.event("Shop"):FireClient(player, { op = "askNotify" })
			Analytics.custom(player, "Notification opt-in asked", nil, nil)
		end
	end)
	CircleService.add(player, "nightly", percentile)
	LedgerService.add(player, "nightly")
	Collection.nightly(player)
	Progress.give(player, "nightly")
	Achievements.check(player)
end
DuelService.onFinished = function(a, b, winner, ranked, standIn)
	local winnerPlayer = if winner == "a" then a elseif winner == "b" then b else nil
	if winnerPlayer and not standIn then
		Memory.highlight(winnerPlayer, "you won at a table in the Library")
	end
	-- Circles count ranked wins only (a friendly between two members can't be farmed).
	if ranked and not standIn then
		local won = if winner == "a" then a elseif winner == "b" then b else nil
		if won then
			CircleService.add(won, "library")
		end
	end
	if not standIn then
		if a then
			SoireeService.record(a, "library", { won = winner == "a" })
		end
		if b then
			SoireeService.record(b, "library", { won = winner == "b" })
		end
	end
	rivalsAfter(a)
	rivalsAfter(b)
	if a then
		LedgerService.add(a, "library", if winner == "a" then 1 else 0)
		Collection.library(a, winner == "a")
		Progress.give(a, "library")
		if winner == "a" then
			Progress.give(a, "libraryWin")
		end
		Achievements.check(a)
	end
	if b then
		LedgerService.add(b, "library", if winner == "b" then 1 else 0)
		Collection.library(b, winner == "b")
		Progress.give(b, "library")
		if winner == "b" then
			Progress.give(b, "libraryWin")
		end
		Achievements.check(b)
	end
	local _ = standIn
end
boot("Rivals", Rivals.start)

Guests.joinLibrary = DuelService.joinFriend
-- (Build 94) A night counted: its badges now (the welcome badge on a first visit, on Roblox too
-- once it has its id in Config.Badges).
Guests.nightCounted = function(player)
	Achievements.check(player, true)
end
Guests.onSettingChanged = function(player, key)
	if key == "showMark" or key == "showCrest" or key == "showFortune" then
		Dressing.nameplate(player)
	elseif key == "velocitySpeed" or key == "velocityAura" then
		Purchases.Velocity.apply(player)
	end
end
local guestsUnlock = TableService.onUnlock
TableService.onUnlock = function(player, room)
	guestsUnlock(player, room)
	if room == "midnight" then
		Collection.badge(player, "midnight")
	end
end
require(script.Parent.Profiles).Loaded:Connect(function(player)
	Collection.arrived(player)
	-- The level on the nameplate, the day's XP for coming, the Gilt and Gems on screen, and any
	-- badge already earned (quietly: what was done before the Badge Book existed).
	Progress.daily(player)
	local data = require(script.Parent.Profiles).get(player)
	if data then
		player:SetAttribute("Gilt", data.gilt)
		player:SetAttribute("Gems", data.gems)
	end
	Achievements.check(player, true)
	-- Badges earned before their Roblox badge was made: on the guest's profile now.
	Achievements.syncRoblox(player)
	GemShop.apply(player)
end)

-- Levels: the boosts (Double XP, an XP Surge) and what a new level brings.
Progress.boost = function(player)
	local b = 1
	-- (Build 88) A brainrot's Quick Study.
	local okStudy, study = pcall(function()
		local data = require(script.Parent.Profiles).get(player)
		return if data then require(script.Parent.Brainrots).boostOf(data, "study") else 0
	end)
	if okStudy and type(study) == "number" and study > 0 then
		b *= 1 + study / 100
	end
	if AdminService.active("doubleXP") then
		b *= ConfigData.Admin.doubleXP
	end
	if GemShop.xpSurge(player) then
		b *= ConfigData.Levels.surge
	end
	-- (Build 96) An XP Rush, bought with Gilt in the Boutique.
	b *= require(script.Parent.Boosters).xpMult(player)
	-- The Friend Booster: more XP with a friend in the house.
	b *= Friends.xpBoost(player)
	return b
end
Progress.levelUp = function(player, level, gilt)
	local data = require(script.Parent.Profiles).get(player)
	if not data then
		return
	end
	data.gilt += gilt
	Analytics.source(player, "Gilt", gilt, data.gilt, "Level " .. tostring(level))
	GiltService.changed(player)
	-- (Build 122) With the piece the level unlocks (for good), if it has one.
	local piece = require(ReplicatedStorage.Shared.Wardrobe).forLevel(level)
	Remotes.event("Shop"):FireClient(player, { op = "levelUp", level = level, title = LevelsShared.title(level), gilt = gilt, piece = piece and piece.name or nil })
	Achievements.check(player)
	if level % ConfigData.Levels.announceEvery == 0 then
		Remotes.event("Salute"):FireAllClients({ op = "levelPublic", name = Names.of(player), userId = player.UserId, level = level, title = LevelsShared.title(level) })
	end
end
-- Every badge counts toward Prestige (a badge given quietly, quietly).
Achievements.given = function(player, _badge, quiet)
	local ok, err = pcall(function()
		require(script.Parent.Prestige).sync(player, quiet)
	end)
	if not ok then
		warn("[Maison] Prestige: " .. tostring(err))
	end
end
-- The Badge Book: a badge said on the guest's screen.
Achievements.notify = function(player, badge, extra)
	local e: { [string]: any } = extra or {}
	local nextUp = e.nextUp
	Remotes.event("Shop"):FireClient(player, {
		op = "badge",
		key = badge.key,
		name = badge.name,
		line = badge.line,
		glyph = badge.glyph,
		tier = badge.tier,
		count = e.count,
		total = e.total,
		nextName = nextUp and nextUp.name,
		nextHave = nextUp and nextUp.have,
		nextTarget = nextUp and nextUp.target,
	})
end
-- Gilt: a Gilt Surge counts, every payment is counted, and the number on screen follows.
GiltService.surge = GemShop.giltBoost
GiltService.rush = require(script.Parent.Boosters).giltMult
GiltService.earned = function(player, paid, fromPlay)
	Achievements.add(player, "giltEarned", paid)
	if fromPlay then
		require(script.Parent.Boosters).earned(player, paid)
	end
end
do
	local changed = GiltService.changed
	GiltService.changed = function(player)
		changed(player)
		local data = require(script.Parent.Profiles).get(player)
		if data then
			player:SetAttribute("Gilt", data.gilt)
		end
		Achievements.check(player)
	end
	local push = CuriosService.push
	CuriosService.push = function(player)
		push(player)
		local data = require(script.Parent.Profiles).get(player)
		if data then
			player:SetAttribute("Gems", data.gems)
		end
		require(script.Parent.Satchel).refresh(player)
	end
	CuriosService.favChanged = function(player)
		require(script.Parent.Satchel).refresh(player)
	end
end
CuriosService.secret = function(player)
	Achievements.award(player, "nightOwl")
end
-- The Gem Shop.
GemShop.award = Achievements.award
GemShop.tally = function(player, stat, n)
	if n > 0 then
		Achievements.tally(player, stat, n)
	else
		Achievements.check(player)
	end
end
boot("The Gem Shop", GemShop.start)
-- (Build 96) Boosters for Gilt (the Boutique): more Gilt, more XP, or a squad on Overtime.
do
	local Boosters = require(script.Parent.Boosters)
	Boosters.squad = function(player, data, mult, seconds, cap)
		return require(script.Parent.Brainrots).overtime(player, data, mult, seconds, cap)
	end
	Boosters.squadRate = function(data)
		return require(script.Parent.Brainrots).rate(data)
	end
	boot("Boosters", Boosters.start)
end
-- (Build 96) Money moves: the Boutique's emotes, their effects shown to everyone near.
boot("Money moves", require(script.Parent.Emotes).start)
-- The Evening Calendar: a present a day for coming back, seven to a week, none ever lost to a
-- missed day (server/Calendar). Its XP and the Badge Book's count follow each present opened.
local Calendar = require(script.Parent.Calendar)
Calendar.xp = function(player: Player, amount: number)
	Progress.add(player, amount, "calendar")
end
Calendar.opened = function(player: Player)
	Achievements.check(player)
end
boot("The Evening Calendar", Calendar.start)
-- (Build 91) The Hourly Drop: on the hour, every hour, the courier's case in the Foyer, once an
-- hour for each guest (server/HourlyDrop). Its XP comes with the count, like everything else's.
local HourlyDrop = require(script.Parent.HourlyDrop)
HourlyDrop.trusted = Integrity.trusted
HourlyDrop.tally = function(player, stat, n, once)
	local counted = Achievements.tally(player, stat, n, once)
	if counted then
		Progress.forStat(player, stat, n)
	end
	return counted
end
boot("The Hourly Drop", HourlyDrop.start)
do
	-- (Build 116) The season's currency (server/FestService): the Fest Stall gives its pieces as the
	-- Shop does, and its brainrot as every curio is given.
	local FestService = require(script.Parent.FestService)
	FestService.ownPiece = Shop.own
	FestService.giveCurio = function(player: Player, data: any, id: string): boolean
		local ok = CuriosService.give(player, data, id, 1, "fests")
		if ok then
			pcall(CuriosService.push, player)
		end
		return ok
	end
	boot("The season's currency", FestService.start)
end
-- (Build 93) The house's welcome gift: a new guest's first brainrot, their choice of three, offered
-- by the Concierge as they first come in (server/WelcomeGift); the first tour waits for it.
local WelcomeGift = require(script.Parent.WelcomeGift)
Concierge.offerGift = WelcomeGift.offer
Concierge.teach = WelcomeGift.teach
-- (Build 149) The heist funnel's step 4: a brand-new guest greeted.
Concierge.greeted = function(player: Player)
	Analytics.reach(player, 4)
end
-- (Build 121) The house tour's gift, once, for finishing it.
Concierge.tourFinished = require(script.Parent.TourGift).finished
Concierge.giftSettled = WelcomeGift.settled
boot("The welcome gift", WelcomeGift.start)
-- (Build 107) The house's codes (Config.Codes), typed in at the Codes key under the dock.
boot("Codes", require(script.Parent.Codes).start)
-- (Build 93) Showtime: every half hour one of the Grand Ballroom's party games is called for eight
-- minutes; a round of it played then pays its bonus once (server/Showtime). Its XP comes with the
-- count, like everything else's.
local Showtime = require(script.Parent.Showtime)
Showtime.tally = function(player, stat, n, once)
	local counted = Achievements.tally(player, stat, n, once)
	if counted then
		Progress.forStat(player, stat, n)
	end
	return counted
end
require(script.Parent.Attractions.Gala).played = Showtime.played
boot("Showtime", Showtime.start)
-- A new guest's welcome: double Gilt for their first half hour of play.
local Newcomer = require(script.Parent.Newcomer)
GiltService.welcome = Newcomer.mult
boot("The newcomer's welcome", Newcomer.start)
-- The daily streak: a little more Gilt for every day in a row, and a Gilt gift at its milestones.
local Streak = require(script.Parent.Streak)
GiltService.streak = Streak.mult
-- (Build 143) The House Regulars: regular weeks counted for good, the ladder, and rest days that keep
-- the streak (counted before the streak moves, so today's regular week banks today's rest day).
local Regulars = require(script.Parent.Regulars)
Streak.rest = function(player, data, missed)
	Regulars.visit(player, data)
	return Regulars.useRest(player, data, missed)
end
boot("The House Regulars", Regulars.start)

-- (Build 144) Friends across servers: gifts that wait in a friend's mailbox until they're in the
-- house (any server), and the Circle's week together, filled from the living house too.
local FriendMail = require(script.Parent.FriendMail)
boot("Gifts between friends", FriendMail.start)
Regulars.visited = function(player)
	CircleService.add(player, "visit")
end
CircleService.goalMet = function(player, info)
	pcall(function()
		Remotes.event("Living"):FireClient(player, { op = "circleGoal", name = info.name, gilt = info.gilt, points = info.points, target = info.target })
	end)
end
boot("The daily streak", Streak.start)
-- (Build 128) Each guest's own earning an hour (squad and play): Gilt purses, commissions and play
-- gifts pay hours of it.
local Income = require(script.Parent.Income)
Income.squad = function(data)
	return require(script.Parent.Brainrots).rate(data)
end
boot("Income", Income.start)
-- (Build 130) Ascension: Gilt spent for a lasting multiplier on everything earned from play and on
-- the squad, with the Brainrot Index's share on the squad too.
local Ascension = require(script.Parent.Ascension)
GiltService.ascension = function(player)
	local d = require(script.Parent.Profiles).get(player)
	return if d then Ascension.mult(d) else 1
end
require(script.Parent.Brainrots).multiplier = Ascension.squadMult
Ascension.settle = function(data)
	require(script.Parent.Brainrots).settle(data)
end
Ascension.ascended = function(player, level)
	Dressing.nameplate(player)
	local Rules = require(game:GetService("ReplicatedStorage").Shared.Ascension)
	require(script.Parent.Herald).feat(player, {
		kind = "ascend",
		title = "ASCENSION " .. Rules.numeral(level),
		line = string.format("ascended: everything they earn is %s now", Rules.multText(Rules.mult(level))),
		glyph = "✦",
		colour = Rules.colour(level),
		everywhere = level >= 10,
	})
end
boot("Ascension", Ascension.start)
-- (Build 131) The Gilded Wheel: a free spin a day, one more for all three Evening Commissions.
local Wheel = require(script.Parent.Wheel)
require(script.Parent.Collection).trioDone = function(player, data)
	if Wheel.earn(player, data, "commissions") then
		require(script.Parent.Collection).notice(player, "The Gilded Wheel", "A spin of the wheel for all three Evening Commissions: it's waiting for you.")
	end
end
boot("The Gilded Wheel", Wheel.start)
-- (Build 129) The house's gifts for time played: Gilt, XP, Squad Overtime and free Lucky Boxes.
local PlayGifts = require(script.Parent.PlayGifts)
PlayGifts.addXp = function(player, xp)
	return require(script.Parent.Progress).add(player, xp, "Play gift")
end
PlayGifts.overtime = function(player, data, mult, seconds)
	return require(script.Parent.Brainrots).overtime(player, data, mult, seconds, seconds * 4) ~= nil
end
PlayGifts.openBox = function(player, data, box)
	local got = require(script.Parent.LuckyBoxes).open(player, data, box)
	require(script.Parent.Curios).push(player)
	return got
end
boot("Play gifts", PlayGifts.start)
-- Moments the Badge Book counts.
require(script.Parent.TradeService).traded = function(player)
	AdminService.tally(player, "trades", 1)
end
SuiteVisits.visited = function(player)
	Achievements.award(player, "suiteVisit")
end
do
	local admire = Social.admire
	Social.admire = function(player, userId)
		local r = admire(player, userId)
		if type(r) == "table" and r.ok then
			Achievements.award(player, "admired")
		end
		return r
	end
	local sign = Social.sign
	Social.sign = function(player, data, line)
		local r = sign(player, data, line)
		if type(r) == "table" and r.ok then
			Achievements.award(player, "guestBook")
		end
		return r
	end
	local circleChanged = CircleService.changed
	CircleService.changed = function(player)
		circleChanged(player)
		local data = require(script.Parent.Profiles).get(player)
		if data and data.circle.id ~= "" then
			Achievements.award(player, "circle")
		end
	end
end
-- The Badge Book on the guest's screen.
require(script.Parent.RemoteGuard).invoke(Remotes.func("BadgeAsk"), "badgeAsk", function(player: Player, _request: unknown): any
	local data = require(script.Parent.Profiles).get(player)
	if not data then
		return { ok = false, why = "Your ledger is still being opened." }
	end
	local view = Achievements.view(data)
	view.ok = true
	return view
end)

-- The Empire: every guest's Fortune and the Wealthiest boards, the herald, and the attractions
-- (Steal a Luxe, the Maison Basement, the Executive Suite). Build your fortune, master the Maison,
-- become the wealthiest. (Loaded inside its own start: a fault in it never stops the house.)
boot("The Empire", function()
	local Empire = require(script.Parent.Empire)
	Empire.isSeated = AdminService.isSeated
	Empire.award = Achievements.award
	Empire.tally = function(player, stat, n, once)
		AdminService.tally(player, stat, n, once)
	end
	Empire.isOwner = AdminService.isAdmin
	-- (Build 129) Keeping a streak that broke, for Gems.
	Empire.ops.streakRestore = function(player)
		return Streak.restore(player)
	end
	-- (Build 130) Ascension: its card, and rising a level.
	Empire.ops.ascension = function(player, r)
		return require(script.Parent.Ascension).ask(player, r)
	end
	Empire.ops.ascend = Empire.ops.ascension
	-- (Build 131) The Gilded Wheel: its card, a spin, and the pack's prompt.
	local function wheelAsk(player, r)
		return require(script.Parent.Wheel).ask(player, r)
	end
	Empire.ops.wheel = wheelAsk
	Empire.ops.wheelSpin = wheelAsk
	Empire.ops.wheelBuy = wheelAsk
	Empire.start()
	-- The attractions count toward the objectives (the Evening, Week's and Season's Commissions).
	-- The owner's grant: an invitation to the Executive Suite.
	AdminService.invite = Empire.Attractions.invite
	Empire.Attractions.progress = function(player, kind, n)
		Collection.event(player, kind :: any, nil, nil, n)
	end
	-- The Maison Basement's Skip a Stage: skips held (by receipt), the purchase window, and using
	-- one at once for a guest in the Basement when its receipt arrives.
	local Basement = require(script.Parent.Attractions.Basement)
	local skips = Purchases.BasementSkip
	Basement.skipsHeld = skips.held
	Basement.useSkip = skips.use
	Basement.offerSkip = skips.offer
	Basement.skipOnSale = skips.onSale
	skips.useNow = function(player: Player): (boolean, string?)
		return Basement.useHeldSkip(Empire.Attractions.ctx, player)
	end
	-- (Build 109) The holograms at the Basement Stair: the Best Times and the Skip a Stage store
	-- (Roblox's own price, bought only through the house's purchase window and receipts).
	local Holograms = require(script.Parent.World.Holograms)
	Holograms.leaders = Basement.leaders
	Holograms.skipPrice = function(): number?
		local key = Purchases.Store.sellable(skips.KEY)
		return if key then require(script.Parent.Purchases.Catalog).price(key) else nil
	end
	Holograms.offerSkip = skips.offer
	Holograms.tell = function(player: Player, title: string, line: string)
		require(script.Parent.Purchases.Perks).tell(player, { op = "notice", title = title, line = line })
	end
	Holograms.start()
	-- Luxury Island: friends at the sunset toast, the Robux liveries, the Exchange's pieces.
	local Island = require(script.Parent.Attractions.Island)
	local Friends = require(script.Parent.Friends)
	Island.friends = Friends.are
	Island.liveryOnSale = Purchases.JetLivery.onSale
	Island.offerLivery = Purchases.JetLivery.offer
	Island.rides.offer = Purchases.IslandRide.offer
	Island.rides.onSale = Purchases.IslandRide.onSale
	Island.ownedChanged = Shop.push
	-- The Satchel: the sidearm, a decoy, the squad and starred curios as items in the hotbar.
	local Satchel = require(script.Parent.Satchel)
	local Executive = require(script.Parent.Attractions.Executive)
	Satchel.carried = function(player: Player)
		return Executive.carried(Empire.Attractions.ctx, player)
	end
	Executive.carriedChanged = Satchel.refresh
	Satchel.start()
	-- (Build 115) The Executive Suite's heist tags nobody out (a tag is a walk back to a
	-- checkpoint), so there's no revive window there any more.
	-- (Build 105) Mischief: Midway Steal in Steal a Luxe, Basement Push in the Basement, each a
	-- prepaid play spent only when it lands (server/Purchases/Mischief).
	local Mischief = Purchases.Mischief
	local LuxeGame = require(script.Parent.Attractions.Luxe)
	local BasementGame = require(script.Parent.Attractions.Basement)
	local mischiefGames: { [string]: any } = { midway = LuxeGame, push = BasementGame }
	for kind: string, game_: any in mischiefGames do
		game_.mischief.held = function(player: Player): number
			return Mischief.held(player, kind)
		end
		game_.mischief.spend = function(player: Player): boolean
			return Mischief.spend(player, kind)
		end
		game_.mischief.onSale = function(): boolean
			return Mischief.onSale(kind)
		end
		game_.mischief.offer = function(player: Player): (boolean, string?)
			return Mischief.offer(player, kind)
		end
	end
end)

-- The Grand Auction, in the Library: the week's lots, bid for in every server at once.
boot("The Grand Auction", function()
	local Auction = require(script.Parent.Auction)
	Auction.award = Achievements.award
	Auction.tally = function(player, stat, n, once)
		AdminService.tally(player, stat, n, once)
	end
	Auction.start()
end)

-- (Build 139) The living house: the day's hunt, the House Rule on the half hour, the week's card
-- with its never-sold prize, the week's spotlight brainrot and this server's House Fund.
boot("The living house", function()
	local LivingS = require(script.Parent.LivingHouse)
	local Living = require(ReplicatedStorage.Shared.LivingHouse)
	local Coll = require(script.Parent.Collection)
	local Saved = require(script.Parent.Profiles)
	LivingS.startRule = function(id, seconds)
		AdminService.startEvent(id, seconds, "The house", true)
	end
	LivingS.ruleActive = AdminService.active
	LivingS.challenge = function(player)
		Analytics.custom(player, "Challenge completed", 1) -- (Build 149: no longer a funnel step)
	end
	LivingS.trusted = Integrity.trusted
	LivingS.circle = function(player, source)
		CircleService.add(player, source)
	end
	LivingS.gifts = function(player, data)
		local v = FriendMail.view(player, data)
		v.ok = true
		v.circle = CircleService.goalView(player, data)
		return v
	end
	LivingS.sendGift = FriendMail.send
	LivingS.notice = function(player, title, line)
		Coll.notice(player, title, line)
	end
	LivingS.celebrate = function()
		pcall(AdminService.fx, "confetti", "The house")
	end
	Coll.progressed = function(player, kind, amount)
		LivingS.fund(player, kind, amount)
	end
	Coll.done = function(player, slot)
		LivingS.fund(player, "commission", 1)
		local data = Saved.get(player)
		if data and slot == "week" then
			LivingS.stamp(player, data, "week")
		end
		LivingS.challenge(player)
	end
	local wheelTrio = Coll.trioDone
	Coll.trioDone = function(player, data)
		wheelTrio(player, data)
		LivingS.stamp(player, data, "trio")
	end
	require(script.Parent.Brainrots).spotlight = function(id)
		if Living.enabled() and Living.spotlight(LivingS.now()) == id then
			return Living.spotlightBoost()
		end
		return 1
	end
	LivingS.start()
end)

-- Last: saved profiles (everything listening for them is connected by now).
local Profiles = require(script.Parent.Profiles)
boot("Profiles", Profiles.start)

Workspace:SetAttribute("MaisonBoot", "open")
if #failed == 0 then
	print(string.format("[Maison] The house is open (%.1f s).", os.clock() - bootStarted))
else
	warn("[Maison] The house is open, but these parts didn't start: " .. table.concat(failed, ", "))
end
