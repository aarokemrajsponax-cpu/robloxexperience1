--!strict
-- (Build 145) Gifts between friends, across servers.
--
-- Once a day a guest may send a free gift to up to Config.FriendMail.sendDaily of their Roblox
-- friends who play here (the server reads the friends list from Roblox; nothing a screen says is
-- trusted). A gift waits in the friend's mailbox (a DataStore, one key per guest) until they're in
-- the house: at once if they're in another server (a MessagingService word to wherever they are),
-- or when they next arrive. Each gift is giftHours of the friend's own earning (floor giftFloor);
-- a guest opens at most receiveDaily a day, and any more wait for the next day. Nothing is sold or
-- random, and a gift never runs out: it waits until it's opened (the mailbox keeps the newest
-- `keep`).
--
-- A guest "plays here" once they have a mailbox: it's made the first time they arrive.

local DataStoreService = game:GetService("DataStoreService")
local MessagingService = game:GetService("MessagingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Names = require(ReplicatedStorage.Shared.Names)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Analytics = require(script.Parent.Analytics)
local Gilt = require(script.Parent.Gilt)
local Income = require(script.Parent.Income)
local Profiles = require(script.Parent.Profiles)

local FriendMail = {}

local TOPIC = "MaisonFriendMail"

export type Friend = { userId: number, name: string, online: boolean }
export type Gift = { from: number, name: string, day: number, at: number }
type Box = { seen: number, name: string, mail: { Gift } }
type Page = { day: number, sent: { number }, opened: number, given: number, got: number }

local function cfg()
	return Config.data.FriendMail
end

-- The clock, Roblox's friends list, account age and cross-server words (replaced in tests).
FriendMail.now = os.time
FriendMail.friendsOf = function(player: Player): { Friend }
	local out: { Friend } = {}
	local ok, pages = pcall(function()
		return Players:GetFriendsAsync(player.UserId)
	end)
	if not ok or not pages then
		return out
	end
	pcall(function()
		while #out < cfg().friendsChecked do
			for _, f in (pages :: any):GetCurrentPage() do
				table.insert(out, { userId = f.Id, name = f.DisplayName or f.Username or "A friend", online = f.IsOnline == true })
				if #out >= cfg().friendsChecked then
					break
				end
			end
			if (pages :: any).IsFinished or #out >= cfg().friendsChecked then
				break
			end
			(pages :: any):AdvanceToNextPageAsync()
		end
	end)
	return out
end
FriendMail.accountAge = function(player: Player): number
	return player.AccountAge
end
FriendMail.publish = function(message: { [string]: any })
	MessagingService:PublishAsync(TOPIC, message)
end
FriendMail.subscribe = function(handler: (message: any) -> ())
	MessagingService:SubscribeAsync(TOPIC, handler)
end

local function day(): number
	return math.floor(FriendMail.now() / 86400)
end

local store: DataStore? = nil
local function getStore(): DataStore?
	if store then
		return store
	end
	local ok, s = pcall(function()
		return DataStoreService:GetDataStore(cfg().storeName)
	end)
	if ok then
		store = s
	end
	return store
end

local event: RemoteEvent? = nil
local function send(player: Player, message: { [string]: any })
	if not event then
		event = Remotes.event("Living")
	end
	pcall(function()
		(event :: RemoteEvent):FireClient(player, message)
	end)
end

-- A guest's own page (made sane: a damaged one is mended), turned over at midnight UTC. Mended in
-- place: the same table every time, so a send or an opening that waits on the store (and yields)
-- never writes to a copy another thread has since replaced.
function FriendMail.page(data: Profiles.Data): Page
	local raw: any = (data :: any).friendMail
	if type(raw) ~= "table" then
		raw = {}
		(data :: any).friendMail = raw
	end
	local function whole(v: any): number
		return if type(v) == "number" and v == v and v >= 0 and v < 1e12 then math.floor(v) else 0
	end
	local clean = type(raw.sent) == "table"
	if clean then
		local seen = {}
		for i, id in raw.sent do
			if type(i) ~= "number" or type(id) ~= "number" or id <= 0 or id ~= math.floor(id) or seen[id] then
				clean = false
				break
			end
			seen[id] = true
		end
	end
	if not clean then
		local sent: { number } = {}
		if type(raw.sent) == "table" then
			for _, id in raw.sent do
				if type(id) == "number" and id > 0 and id == math.floor(id) and not table.find(sent, id) and #sent < 50 then
					table.insert(sent, id)
				end
			end
		end
		raw.sent = sent
	end
	raw.day = if type(raw.day) == "number" and raw.day == raw.day then math.floor(raw.day) else -1
	raw.opened = whole(raw.opened)
	raw.given = whole(raw.given)
	raw.got = whole(raw.got)
	if raw.day ~= day() then
		raw.day = day()
		raw.sent = {}
		raw.opened = 0
	end
	return raw :: Page
end

-- A mailbox as read from the store, made sane.
local function boxOf(v: any): Box?
	if type(v) ~= "table" then
		return nil
	end
	local mail: { Gift } = {}
	if type(v.mail) == "table" then
		for _, g in v.mail do
			if type(g) == "table" and type(g.from) == "number" and type(g.day) == "number" then
				table.insert(mail, { from = g.from, name = if type(g.name) == "string" then string.sub(g.name, 1, 40) else "A friend", day = g.day, at = if type(g.at) == "number" then g.at else 0 })
			end
		end
	end
	return { seen = if type(v.seen) == "number" then v.seen else 0, name = if type(v.name) == "string" then v.name else "", mail = mail }
end

-- Who of a guest's friends play here: read once, kept for a while (shared by the whole server).
local playsHere: { [number]: { yes: boolean, at: number } } = {}
local PLAYS_SECONDS = 600
local function plays(userId: number): boolean?
	if Players:GetPlayerByUserId(userId) then
		return true
	end
	local known = playsHere[userId]
	if known and os.clock() - known.at < PLAYS_SECONDS then
		return known.yes
	end
	local s = getStore()
	if not s then
		return nil
	end
	local ok, v = pcall(function()
		return s:GetAsync(tostring(userId))
	end)
	if not ok then
		return nil
	end
	local yes = boxOf(v) ~= nil
	playsHere[userId] = { yes = yes, at = os.clock() }
	return yes
end

-- A guest's friends list, kept for a while.
local friendCache: { [Player]: { list: { Friend }, at: number } } = {}
local FRIENDS_SECONDS = 600

local function friendsOf(player: Player): { Friend }
	local c = friendCache[player]
	if c and os.clock() - c.at < FRIENDS_SECONDS then
		return c.list
	end
	local list = FriendMail.friendsOf(player)
	friendCache[player] = { list = list, at = os.clock() }
	return list
end

-- Finding out which of a guest's friends play here takes a read each (the first time): done in the
-- background, so the Friends tab never waits on it. The guest's screen is told when it's done.
local scanning: { [Player]: boolean } = {}
local lastScan: { [Player]: number } = {} -- (a store that's failing isn't asked again at once)

-- Forgets what was read (friends lists, who plays here): for tests, and the owner's console.
function FriendMail.forget()
	table.clear(playsHere)
	table.clear(friendCache)
	table.clear(lastScan)
end
local function known(player: Player): boolean
	local c = friendCache[player]
	if not c or os.clock() - c.at >= FRIENDS_SECONDS then
		return false
	end
	for _, f in c.list do
		local k = playsHere[f.userId]
		if not Players:GetPlayerByUserId(f.userId) and not (k and os.clock() - k.at < PLAYS_SECONDS) then
			return false
		end
	end
	return true
end
local function scan(player: Player)
	if scanning[player] then
		return
	end
	scanning[player] = true
	task.spawn(function()
		for _, f in friendsOf(player) do
			if player.Parent ~= Players then
				break
			end
			plays(f.userId)
		end
		scanning[player] = nil
		lastScan[player] = os.clock()
		if player.Parent == Players then
			send(player, { op = "giftsReady" })
		end
	end)
end

-- Opens what waits in a guest's mailbox (at most what's left of the day's receiveDaily), and
-- marks them as playing here. Returns the gifts opened. One opening at a time for each guest (a
-- word from another server and their arrival can come together): one asked for meanwhile runs
-- once more after.
local collecting: { [Player]: boolean } = {}
local again: { [Player]: boolean } = {}
local collectOnce: (Player, Profiles.Data) -> { Gift }
function FriendMail.collect(player: Player, data: Profiles.Data): { Gift }
	if not cfg().enabled then
		return {}
	end
	if collecting[player] then
		again[player] = true
		return {}
	end
	collecting[player] = true
	local ok, got = pcall(collectOnce, player, data)
	while again[player] and player.Parent == Players do
		again[player] = nil
		local ok2, more = pcall(collectOnce, player, data)
		if ok2 and ok then
			for _, g in more do
				table.insert(got, g)
			end
		end
	end
	again[player] = nil
	collecting[player] = nil
	return if ok then got else {}
end

collectOnce = function(player: Player, data: Profiles.Data): { Gift }
	local p: Page = FriendMail.page(data)
	local cap: number = cfg().receiveDaily
	local room = math.max(0, cap - p.opened)
	local s = getStore()
	if not s then
		return {}
	end
	local taken: { Gift } = {}
	local left = 0
	local ok = pcall(function()
		s:UpdateAsync(tostring(player.UserId), function(old: any)
			-- (This may run more than once: what's taken is worked out afresh each time.)
			local box: Box = boxOf(old) or { seen = 0, name = "", mail = {} :: { Gift } }
			taken = {}
			local keep: { Gift } = {}
			for _, g in box.mail do
				if #taken < room then
					table.insert(taken, g)
				else
					table.insert(keep, g)
				end
			end
			left = #keep
			return { seen = FriendMail.now(), name = Names.of(player), mail = keep }
		end)
	end)
	if not ok then
		return {}
	end
	playsHere[player.UserId] = { yes = true, at = os.clock() }
	for _, g in taken do
		local gilt = Gilt.give(player, data, Income.hours(data, cfg().giftHours, cfg().giftFloor), "A friend's gift")
		p.opened += 1
		p.got += 1
		Analytics.custom(player, "Friend gift opened", 1, { from = g.from })
		send(player, { op = "giftIn", from = g.from, name = g.name, gilt = gilt, waiting = left, canReturn = not table.find(p.sent, g.from) and #p.sent < cfg().sendDaily })
		-- A word to the sender, wherever they are: their gift was opened.
		task.spawn(function()
			pcall(FriendMail.publish, { to = g.from, opened = Names.of(player) })
		end)
	end
	return taken
end

-- Sends a gift to a friend (by the guest's own hand). Checked here: a friend on Roblox, who plays
-- here, not sent to already today, within the day's sendDaily, from an account old enough.
function FriendMail.send(player: Player, data: Profiles.Data, toUserId: number): { [string]: any }
	local c = cfg()
	if not c.enabled then
		return { ok = false, why = "Gifts between friends are resting today." }
	elseif toUserId == player.UserId then
		return { ok = false, why = "A gift is for a friend." }
	end
	local p = FriendMail.page(data)
	if table.find(p.sent, toUserId) then
		return { ok = false, why = "You've sent them a gift today. Another tomorrow." }
	elseif #p.sent >= c.sendDaily then
		return { ok = false, why = string.format("That's your %d gifts for today. More tomorrow.", c.sendDaily) }
	elseif FriendMail.accountAge(player) < c.minAccountAgeDays then
		return { ok = false, why = "Gifts open up once your account is a week old." }
	end
	local friend: Friend? = nil
	for _, f in friendsOf(player) do
		if f.userId == toUserId then
			friend = f
			break
		end
	end
	if not friend then
		return { ok = false, why = "Gifts go to your friends on Roblox." }
	end
	local s = getStore()
	if not s then
		return { ok = false, why = "The post is closed in this place." }
	end
	-- Counted before the write, so two quick presses can't send two.
	table.insert(p.sent, toUserId)
	local fromName = Names.of(player)
	local today = day()
	local noBox = false
	local ok = pcall(function()
		s:UpdateAsync(tostring(toUserId), function(old: any)
			local box = boxOf(old)
			if not box then
				noBox = true
				return nil -- they've never been here: nothing to deliver to
			end
			noBox = false
			for _, g in box.mail do
				if g.from == player.UserId and g.day == today then
					return nil -- (already there)
				end
			end
			table.insert(box.mail, { from = player.UserId, name = fromName, day = today, at = FriendMail.now() })
			while #box.mail > c.keep do
				table.remove(box.mail, 1)
			end
			return box
		end)
	end)
	if not ok or noBox then
		local i = table.find(p.sent, toUserId)
		if i then
			table.remove(p.sent, i)
		end
		return { ok = false, why = if noBox then (friend :: Friend).name .. " hasn't been to the house yet. Invite them first." else "The post is busy. Try again in a moment." }
	end
	p.given += 1
	Analytics.custom(player, "Friend gift sent", 1, { left = c.sendDaily - #p.sent })
	-- A friend in this very server opens it now; one elsewhere is sent word.
	local here = Players:GetPlayerByUserId(toUserId)
	local hereData = here and Profiles.get(here)
	if here and hereData then
		task.spawn(FriendMail.collect, here, hereData)
	else
		task.spawn(function()
			pcall(FriendMail.publish, { to = toUserId })
		end)
	end
	return { ok = true, name = (friend :: Friend).name, left = c.sendDaily - #p.sent }
end

-- What the Friends tab shows: gifts left today, and each friend who plays here.
function FriendMail.view(player: Player, data: Profiles.Data): { [string]: any }
	local c = cfg()
	local p = FriendMail.page(data)
	local list = {}
	local looking = false
	if c.enabled then
		-- Only what's known already (the rest is looked up in the background; the screen is told).
		if not known(player) and not (lastScan[player] and os.clock() - lastScan[player] < 60) then
			scan(player)
		end
		looking = scanning[player] == true
		local cached = friendCache[player]
		for _, f in (if cached then cached.list else {}) :: { Friend } do
			local k = playsHere[f.userId]
			if Players:GetPlayerByUserId(f.userId) or (k and k.yes) then
				table.insert(list, {
					userId = f.userId,
					name = f.name,
					online = f.online,
					here = Players:GetPlayerByUserId(f.userId) ~= nil,
					sent = table.find(p.sent, f.userId) ~= nil,
				})
			end
		end
		table.sort(list, function(a, b)
			if a.here ~= b.here then
				return a.here
			elseif a.online ~= b.online then
				return a.online
			end
			return a.name < b.name
		end)
	end
	return {
		enabled = c.enabled,
		left = math.max(0, c.sendDaily - #p.sent),
		sendDaily = c.sendDaily,
		opened = p.opened,
		receiveDaily = c.receiveDaily,
		gift = Income.hours(data, c.giftHours, c.giftFloor),
		given = p.given,
		got = p.got,
		friends = list,
		looking = looking,
	}
end

function FriendMail.start()
	Profiles.Loaded:Connect(function(player: Player, data: Profiles.Data)
		task.spawn(FriendMail.collect, player, data)
	end)
	for _, player in Players:GetPlayers() do
		local data = Profiles.get(player)
		if data then
			task.spawn(FriendMail.collect, player, data)
		end
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		friendCache[player] = nil
		scanning[player] = nil
		lastScan[player] = nil
		collecting[player] = nil
		again[player] = nil
	end)
	task.spawn(function()
		pcall(FriendMail.subscribe, function(message: any)
			local m = if type(message) == "table" then message.Data else nil
			if type(m) ~= "table" or type(m.to) ~= "number" then
				return
			end
			local player = Players:GetPlayerByUserId(m.to)
			local data = player and Profiles.get(player)
			if not player or not data then
				return
			end
			if type(m.opened) == "string" then
				send(player, { op = "giftOpened", name = string.sub(m.opened, 1, 40) })
			else
				FriendMail.collect(player, data)
			end
		end)
	end)
	-- A word can be lost: everyone here looks in their mailbox now and then (a read; it's opened,
	-- a write, only when something waits and they can open more today).
	task.spawn(function()
		while true do
			task.wait(cfg().pollSeconds)
			if cfg().enabled then
				for _, player in Players:GetPlayers() do
					local data = Profiles.get(player)
					if data and FriendMail.page(data).opened < cfg().receiveDaily then
						task.spawn(function()
							local s = getStore()
							local ok, v = pcall(function()
								return if s then s:GetAsync(tostring(player.UserId)) else nil
							end)
							local box = if ok then boxOf(v) else nil
							if box and #box.mail > 0 and player.Parent == Players then
								FriendMail.collect(player, data)
							end
						end)
					end
				end
			end
		end
	end)
end

return FriendMail
