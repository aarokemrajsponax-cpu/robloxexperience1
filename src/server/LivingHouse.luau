--!strict
-- (Build 139) The living house on the server (shared/LivingHouse says what's on; shared/
-- WeeklyContent has the weeks):
--
--   The daily hunt   Config.Living.huntPieces pieces hidden round the house each day (UTC), in rooms
--                    the date chooses, the same in every server. A guest walks up to one to find it
--                    (once a day each); the server sees it, from where the guest stands. Every
--                    piece pays a little, all of them an hour of the guest's own earning and a copy
--                    of the week's spotlight brainrot. A friend near enough shares the find: both
--                    are paid for it, so the hunt goes faster together.
--   The House Rule   one of the week's gentle events a day, run every hour for a few minutes on
--                    the clock (server/AdminService.startEvent).
--   The week's card  stamps for the hunt, all three Evening Commissions, three finds shared with a
--                    friend, a House Fund and the Week's Commission. Config.Living.stampsNeeded of
--                    them win the week's prize (a Wardrobe piece never sold) and some Gilt.
--   The House Fund   everyone in a server fills it together, once an hour, from what they do; when
--                    it's full everyone who put something in is paid and gets a stamp.
--   Friends compared (Build 140) a guest's collection beside each of their friends' in the server.
--   The Regulars    (Build 143) server/Regulars: its figures ride along with the rest (`regulars`).
--
-- Kept in the guest's record (`living`: today's finds and shares; the week's card). Nothing a screen
-- sends says what was found, paid or stamped: it can only ask what's on.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local BrainrotList = require(ReplicatedStorage.Shared.Brainrots)
local CurioList = require(ReplicatedStorage.Shared.Curios)
local Layout = require(ReplicatedStorage.Shared.Layout)
local Living = require(ReplicatedStorage.Shared.LivingHouse)
local Config = require(ReplicatedStorage.Shared.Config)
local Names = require(ReplicatedStorage.Shared.Names)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Wardrobe = require(ReplicatedStorage.Shared.Wardrobe)
local WeeklyContent = require(ReplicatedStorage.Shared.WeeklyContent)

local Analytics = require(script.Parent.Analytics)
local Friends = require(script.Parent.Friends)
local Gilt = require(script.Parent.Gilt)
local Income = require(script.Parent.Income)
local Profiles = require(script.Parent.Profiles)
local RemoteGuard = require(script.Parent.RemoteGuard)

local LivingS = {}

-- The clock (a test can set it).
LivingS.now = function(): number
	return os.time()
end

-- Set by Main (kept as hooks so this module never requires them).
LivingS.startRule = function(_id: string, _seconds: number) end -- AdminService.startEvent
LivingS.ruleActive = function(_id: string): boolean
	return false
end
LivingS.trusted = function(_player: Player): boolean -- Integrity.trusted: not mid-teleport, not flying
	return true
end
LivingS.notice = function(_player: Player, _title: string, _line: string) end
LivingS.celebrate = function() end -- the House Fund filled: confetti for everyone here
LivingS.challenge = function(_player: Player) end -- a challenge finished (the onboarding funnel)
LivingS.giveBrainrot = function(player: Player, data: Profiles.Data, id: string): boolean
	local Curios = require(script.Parent.Curios) :: any
	local ok = Curios.give(player, data, id, 1, "hunt") == true
	if ok then
		pcall(function()
			require(script.Parent.Brainrots).arrived(player, data, id)
			Curios.push(player)
		end)
	end
	return ok
end
LivingS.holds = function(data: Profiles.Data, id: string): number
	return (require(script.Parent.Curios) :: any).count(data, id)
end
-- (Build 144) Friends across servers (set by Main): something done here counts for the guest's
-- Circle (CircleService.add); the Friends tab's gifts and Circle week; a gift sent.
LivingS.circle = function(_player: Player, _source: string) end
LivingS.gifts = function(_player: Player, _data: Profiles.Data): { [string]: any }
	return { ok = false }
end
LivingS.sendGift = function(_player: Player, _data: Profiles.Data, _userId: number): { [string]: any }
	return { ok = false, why = "Gifts aren't open here." }
end
-- (Build 143) The Regulars tab's figures (server/Regulars.state).
LivingS.regulars = function(player: Player, data: Profiles.Data): { [string]: any }
	return (require(script.Parent.Regulars) :: any).state(player, data)
end
LivingS.areFriends = function(a: Player, b: Player): boolean
	return Friends.are(a, b)
end

local livingEvent: RemoteEvent? = nil
local function send(player: Player, message: { [string]: any })
	local ev = livingEvent
	if ev then
		pcall(function()
			ev:FireClient(player, message)
		end)
	end
end

local function cfg(): { [string]: any }
	local c = (Config.data :: any).Living
	return if type(c) == "table" then c else {}
end

---------------------------------------------------------------------------------------------------
-- The guest's record
---------------------------------------------------------------------------------------------------
export type Page = { day: number, found: { [string]: boolean }, shared: number, done: boolean }
export type Card = { week: number, theme: string, stamps: { [string]: boolean }, prize: boolean }

function LivingS.page(data: Profiles.Data): Page
	local d = data :: any
	if type(d.living) ~= "table" then
		d.living = {}
	end
	local L = d.living
	local today = Living.day(LivingS.now())
	if type(L.hunt) ~= "table" or L.hunt.day ~= today then
		L.hunt = { day = today, found = {}, shared = 0, done = false }
	end
	local h = L.hunt
	h.found = if type(h.found) == "table" then h.found else {}
	h.shared = if type(h.shared) == "number" then h.shared else 0
	h.done = h.done == true
	return h :: Page
end

function LivingS.card(data: Profiles.Data): Card
	local d = data :: any
	if type(d.living) ~= "table" then
		d.living = {}
	end
	local L = d.living
	local t = LivingS.now()
	local week = Living.week(t)
	if type(L.card) ~= "table" or L.card.week ~= week then
		L.card = { week = week, theme = Living.theme(t).id, stamps = {}, prize = false }
	end
	local c = L.card
	c.stamps = if type(c.stamps) == "table" then c.stamps else {}
	c.prize = c.prize == true
	return c :: Card
end

local function count(c: Card): number
	local n = 0
	for _, v in c.stamps do
		if v == true then
			n += 1
		end
	end
	return n
end
LivingS.count = count

local function foundSet(h: Page): { [number]: boolean }
	local out = {}
	for k, v in h.found do
		local i = tonumber(k)
		if i and v == true then
			out[i] = true
		end
	end
	return out
end

local function foundList(h: Page): { number }
	local out = {}
	for i in foundSet(h) do
		table.insert(out, i)
	end
	table.sort(out)
	return out
end

-- What the guest's own screen needs without asking: the pieces they've found today (it hides
-- them) and the card's stamps (the TODAY chip).
local function mark(player: Player, h: Page?, c: Card?)
	pcall(function()
		if h then
			player:SetAttribute("LivingDay", h.day)
			player:SetAttribute("LivingFound", table.concat(foundList(h) :: { any }, ","))
			player:SetAttribute("LivingHuntDone", h.done)
		end
		if c then
			player:SetAttribute("LivingStamps", count(c))
			player:SetAttribute("LivingPrize", c.prize)
		end
	end)
end

---------------------------------------------------------------------------------------------------
-- The week's card
---------------------------------------------------------------------------------------------------
-- (Build 143) The week a card was started in (kept on the card): its prize is the one the guest was
-- shown, even if the rotation changes mid-week (an update adds weeks).
local function cardWeek(c: Card): WeeklyContent.Week
	return WeeklyContent.byId[c.theme] or Living.theme(LivingS.now())
end

local function awardPrize(player: Player, data: Profiles.Data, c: Card)
	c.prize = true
	local w = cardWeek(c)
	local item = Wardrobe.get(w.prize)
	local hourly = Income.hourly(data)
	local gilt = Living.prizeGilt(hourly)
	local piece: { [string]: any }? = nil
	if item and not data.owned[item.id] then
		data.owned[item.id] = true
		piece = { id = item.id, name = item.name, kind = item.kind, kindName = Wardrobe.KindNames[item.kind], rarity = item.rarity, style = item.style, line = item.line }
	else
		-- (Already theirs from this week's last turn: its Gilt twice over instead.)
		gilt *= 2
	end
	local paid = Gilt.give(player, data, gilt, w.name .. "'s card")
	Analytics.custom(player, "Week card prize", count(c), { week = w.id, new = piece ~= nil })
	send(player, { op = "prize", week = w.name, piece = piece, gilt = paid })
end

-- Stamps the guest's card for `kind` (LivingHouse.Stamps), once a day (or a week). True if new.
function LivingS.stamp(player: Player, data: Profiles.Data, kind: string): boolean
	if not Living.enabled() then
		return false
	end
	local key = Living.stampKey(kind, LivingS.now())
	if not key then
		return false
	end
	local c = LivingS.card(data)
	if c.stamps[key] then
		return false
	end
	c.stamps[key] = true
	local n = count(c)
	mark(player, nil, c)
	task.spawn(LivingS.circle, player, "stamp")
	local s = Living.stampByKind[kind]
	send(player, { op = "stamp", kind = kind, name = s.name, count = n, need = Living.need() })
	Analytics.custom(player, "Week card stamp", n, { kind = kind })
	if n >= Living.need() and not c.prize then
		awardPrize(player, data, c)
		mark(player, nil, c)
	end
	return true
end

---------------------------------------------------------------------------------------------------
-- The House Fund (this server's, this hour's)
---------------------------------------------------------------------------------------------------
local fund = { hour = -1, points = 0, by = {} :: { [number]: number }, done = false }

local function fundTarget(): number
	return Living.fundTarget(#Players:GetPlayers())
end

local function fundSync()
	pcall(function()
		Workspace:SetAttribute("FundPoints", fund.points)
		Workspace:SetAttribute("FundTarget", fundTarget())
		Workspace:SetAttribute("FundDone", fund.done)
		Workspace:SetAttribute("FundEnds", (fund.hour + 1) * Living.HOUR)
	end)
end

local function fundRoll()
	local h = Living.hour(LivingS.now())
	if fund.hour ~= h then
		fund.hour = h
		fund.points = 0
		fund.by = {}
		fund.done = false
		fundSync()
	end
end

local function fundFill()
	fund.done = true
	fundSync()
	for _, player in Players:GetPlayers() do
		local put = fund.by[player.UserId]
		local data = Profiles.get(player)
		if put and put > 0 and data then
			local paid = Gilt.give(player, data, Living.fundGilt(Income.hourly(data)), "The House Fund")
			send(player, { op = "fund", gilt = paid, put = put })
			LivingS.stamp(player, data, "fund")
			task.spawn(LivingS.circle, player, "fund")
		end
	end
	pcall(LivingS.celebrate)
	local anyone = Players:GetPlayers()[1]
	if anyone then
		Analytics.custom(anyone, "House Fund filled", #Players:GetPlayers(), {})
	end
end

-- Something a guest did puts points into this server's Fund (Config Living.fundPoints).
function LivingS.fund(player: Player, kind: string, n: number?)
	if not Living.enabled() then
		return
	end
	fundRoll()
	if fund.done then
		return
	end
	local pts = Living.fundPoints(kind) * math.clamp(math.floor(n or 1), 1, 3)
	if pts <= 0 then
		return
	end
	fund.points += pts
	fund.by[player.UserId] = (fund.by[player.UserId] or 0) + pts
	if fund.points >= fundTarget() then
		fundFill()
	else
		fundSync()
	end
end

function LivingS.fundState(player: Player): { [string]: any }
	fundRoll()
	return { points = fund.points, target = fundTarget(), mine = fund.by[player.UserId] or 0, done = fund.done, endsIn = (fund.hour + 1) * Living.HOUR - LivingS.now() }
end

---------------------------------------------------------------------------------------------------
-- The daily hunt
---------------------------------------------------------------------------------------------------
type Piece = { i: number, at: Vector3, room: string, part: BasePart? }
local pieces: { Piece } = {}
local placedDay = -1
local folder: Folder? = nil

local function roomBox(roomId: string): Layout.Box?
	for _, r in WeeklyContent.HuntRooms do
		if r.id == roomId then
			local room = (Layout :: any)[r.layout]
			return if type(room) == "table" then room.zone else nil
		end
	end
	return nil
end

local function tablesAll(): { Vector3 }
	local list = {}
	pcall(function()
		for _, room in Layout.Rooms :: { [string]: any } do
			for _, t in room.tables :: { Vector3 } do
				table.insert(list, t)
			end
		end
	end)
	return list
end

-- A spot in room `roomId` to hide a piece: a surface found from above (a sideboard, a shelf, the
-- floor), never a sorting table, a seat or anything that moves, away from the other pieces.
function LivingS.spotIn(roomId: string, rng: Random, taken: { Vector3 }): Vector3
	local z = roomBox(roomId) or Layout.Foyer.zone
	local floorY = if z.min.Y > 10 then Layout.CLUB else Layout.FLOOR
	local avoid = tablesAll()
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore: { Instance } = {}
	if folder then
		table.insert(ignore, folder)
	end
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(ignore, p.Character)
		end
	end
	params.FilterDescendantsInstances = ignore
	for _ = 1, 30 do
		local px = rng:NextNumber(z.min.X + 3, z.max.X - 3)
		local pz = rng:NextNumber(z.min.Z + 3, z.max.Z - 3)
		local at: Vector3? = nil
		local ok, hit = pcall(function()
			return Workspace:Raycast(Vector3.new(px, floorY + 9, pz), Vector3.new(0, -12, 0), params)
		end)
		if ok and hit then
			local part = hit.Instance
			local model = part:FindFirstAncestorWhichIsA("Model")
			local moving = not (part :: BasePart).Anchored or (model ~= nil and model:FindFirstChildOfClass("Humanoid") ~= nil)
			local good = hit.Normal.Y > 0.75 and hit.Position.Y >= floorY - 0.5 and hit.Position.Y <= floorY + 7
			if good and not moving and part.Transparency < 0.5 and not string.find(part.Name, "Felt") and not string.find(part.Name, "Seat") then
				at = hit.Position
			end
		elseif not ok or hit == nil then
			at = Vector3.new(px, floorY + 0.05, pz)
		end
		if at then
			local clear = true
			for _, t in avoid do
				if Vector3.new(at.X - t.X, 0, at.Z - t.Z).Magnitude < 8 then
					clear = false
					break
				end
			end
			for _, o in taken do
				if (o - at).Magnitude < 10 then
					clear = false
					break
				end
			end
			if clear then
				return at
			end
		end
	end
	local mid = (z.min + z.max) / 2
	return Vector3.new(mid.X + rng:NextNumber(-4, 4), floorY + 0.05, mid.Z + rng:NextNumber(-4, 4))
end

-- What a piece looks like: the week's colour and shape, lit, with a little sparkle. (Every guest
-- sees the same pieces; a guest's own screen hides the ones they've found.)
local function makePiece(f: Folder, i: number, at: Vector3, day: number): BasePart
	local w = Living.theme(LivingS.now())
	local h = w.hunt
	local p = Instance.new("Part")
	p.Name = "HuntPiece"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Color = h.colour
	if h.shape == "ball" then
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.new(1.2, 1.2, 1.2)
		p.Material = Enum.Material.SmoothPlastic
		p.Reflectance = 0.25
		p.CFrame = CFrame.new(at + Vector3.new(0, 0.7, 0))
	elseif h.shape == "coin" then
		p.Shape = Enum.PartType.Cylinder
		p.Size = Vector3.new(0.25, 1.5, 1.5)
		p.Material = Enum.Material.Metal
		p.CFrame = CFrame.new(at + Vector3.new(0, 0.85, 0)) * CFrame.Angles(0, math.rad(i * 37), 0)
	elseif h.shape == "key" then
		p.Size = Vector3.new(0.3, 0.3, 1.8)
		p.Material = Enum.Material.Metal
		p.CFrame = CFrame.new(at + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, math.rad(i * 53), 0)
		local ring = Instance.new("Part")
		ring.Name = "Bow"
		ring.Shape = Enum.PartType.Cylinder
		ring.Size = Vector3.new(0.2, 0.8, 0.8)
		ring.Anchored, ring.CanCollide, ring.CanQuery, ring.CanTouch = true, false, false, false
		ring.Material = Enum.Material.Metal
		ring.Color = h.colour
		ring.CFrame = p.CFrame * CFrame.new(0, 0, -1.1) * CFrame.Angles(0, 0, math.rad(90))
		ring.Parent = p
	else
		p.Size = Vector3.new(0.9, 0.9, 0.9)
		p.Material = Enum.Material.Glass
		p.Transparency = 0.15
		p.CFrame = CFrame.new(at + Vector3.new(0, 0.75, 0)) * CFrame.Angles(math.rad(45), math.rad(i * 29), math.rad(45))
	end
	local light = Instance.new("PointLight")
	light.Color = h.colour
	light.Brightness = 1.4
	light.Range = 9
	light.Parent = p
	local glint = Instance.new("ParticleEmitter")
	glint.Name = "Glint"
	glint.Color = ColorSequence.new(h.colour, Color3.fromRGB(255, 250, 230))
	glint.LightEmission = 1
	glint.Rate = 3
	glint.Lifetime = NumberRange.new(0.6, 1.1)
	glint.Speed = NumberRange.new(0.4, 1)
	glint.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 0) })
	glint.Parent = p
	p:SetAttribute("Id", i)
	p:SetAttribute("Day", day)
	p.Parent = f
	return p
end

-- Hides day `day`'s pieces (the old day's go).
function LivingS.place(day: number)
	if folder then
		folder:Destroy()
	end
	pieces = {}
	placedDay = day
	local f = Instance.new("Folder")
	f.Name = "LivingHunt"
	f:SetAttribute("Day", day)
	f.Parent = Workspace
	folder = f
	local rng = Random.new(Living.huntSeed(day))
	local taken: { Vector3 } = {}
	for i, room in Living.huntRooms(day) do
		local at = LivingS.spotIn(room, rng, taken)
		table.insert(taken, at)
		local part: BasePart? = nil
		local ok, made = pcall(makePiece, f, i, at, day)
		if ok then
			part = made
		end
		table.insert(pieces, { i = i, at = at, room = room, part = part })
	end
end

-- For tests: today's pieces (their number, room and place).
function LivingS.pieces(): { { i: number, at: Vector3, room: string } }
	local out = {}
	for _, p in pieces do
		table.insert(out, { i = p.i, at = p.at, room = p.room })
	end
	return out
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- A friend's found piece `i` shared with this guest (they were near), or this guest's own find.
local function give(player: Player, data: Profiles.Data, i: number, by: Player?)
	local h = LivingS.page(data)
	if h.found[tostring(i)] then
		return
	end
	h.found[tostring(i)] = true
	local hourly = Income.hourly(data)
	local w = Living.theme(LivingS.now())
	local gilt = Gilt.give(player, data, Living.pieceGilt(hourly), "The daily hunt")
	LivingS.fund(player, "hunt")
	task.spawn(LivingS.circle, player, "hunt")
	if by then
		h.shared += 1
	end
	local found = foundSet(h)
	local n = 0
	for _ in found do
		n += 1
	end
	local total = Living.huntCount()
	mark(player, h, nil)
	send(player, { op = "found", i = i, gilt = gilt, found = n, total = total, by = if by then Names.of(by) else nil, one = w.hunt.one, where = Living.whereLeft(h.day, found) })
	if n >= total and not h.done then
		h.done = true
		mark(player, h, nil)
		local reward = Gilt.give(player, data, Living.huntGilt(hourly), "The daily hunt, every piece")
		local copy = LivingS.giveBrainrot(player, data, w.spotlight)
		local name = (CurioList.byId[w.spotlight] or { name = w.spotlight }).name
		send(player, { op = "huntDone", gilt = reward, spotlight = if copy then name else nil, many = w.hunt.many })
		Analytics.custom(player, "Daily hunt done", total, { week = w.id })
		LivingS.stamp(player, data, "hunt")
		pcall(LivingS.challenge, player)
	end
	if by and h.shared >= math.max(1, math.floor(tonumber(cfg().togetherShares) or 3)) then
		LivingS.stamp(player, data, "together")
	end
end

-- Guest `player` found piece `i`: theirs, and every friend's near enough who hasn't found it.
function LivingS.find(player: Player, i: number)
	local data = Profiles.get(player)
	if not data then
		return
	end
	local h = LivingS.page(data)
	if h.found[tostring(i)] then
		return
	end
	give(player, data, i, nil)
	local root = rootOf(player)
	if not root then
		return
	end
	local reach = tonumber(cfg().shareReach) or 60
	local sharedWith = 0
	for _, other in Players:GetPlayers() do
		if other ~= player and LivingS.areFriends(player, other) then
			local od = Profiles.get(other)
			local oroot = rootOf(other)
			if od and oroot and (oroot.Position - root.Position).Magnitude <= reach and not LivingS.page(od).found[tostring(i)] then
				give(other, od, i, player)
				sharedWith += 1
			end
		end
	end
	if sharedWith > 0 then
		-- (The finder shared it too: that counts toward their "Found together".)
		h.shared += 1
		send(player, { op = "shared", n = sharedWith })
		if h.shared >= math.max(1, math.floor(tonumber(cfg().togetherShares) or 3)) then
			LivingS.stamp(player, data, "together")
		end
	end
end

-- Looks for guests standing at a piece they haven't found (the server's eyes, a few times a second).
function LivingS.step()
	if not Living.enabled() then
		return
	end
	local day = Living.day(LivingS.now())
	if day ~= placedDay then
		LivingS.place(day)
	end
	local reach = tonumber(cfg().huntReach) or 6
	for _, player in Players:GetPlayers() do
		local data = Profiles.get(player)
		if not data then
			continue
		end
		local h = LivingS.page(data)
		if player:GetAttribute("LivingDay") ~= h.day then
			-- (A guest just here, or a new day: their screen learns what they've found.)
			mark(player, h, LivingS.card(data))
		end
		local root = rootOf(player)
		if not root or not LivingS.trusted(player) then
			continue
		end
		local pos = root.Position
		for _, p in pieces do
			if not h.found[tostring(p.i)] and Vector3.new(p.at.X - pos.X, 0, p.at.Z - pos.Z).Magnitude <= reach and math.abs(p.at.Y - pos.Y) < 7 then
				LivingS.find(player, p.i)
				break
			end
		end
	end
end

---------------------------------------------------------------------------------------------------
-- The House Rule: the day's event, every hour for a few minutes
---------------------------------------------------------------------------------------------------
local begun: { [string]: boolean } = {}
function LivingS.ruleTick()
	if not Living.enabled() then
		return
	end
	local t = LivingS.now()
	local on, _, e = Living.ruleWindow(t)
	if not on or e - t < 45 then
		return
	end
	local id = Living.rule(t)
	local key = id .. ":" .. tostring(Living.hour(t))
	if begun[key] or LivingS.ruleActive(id) then
		return
	end
	begun[key] = true
	LivingS.startRule(id, e - t)
end

---------------------------------------------------------------------------------------------------
-- What the TODAY card shows
---------------------------------------------------------------------------------------------------
function LivingS.state(player: Player, data: Profiles.Data): { [string]: any }
	local t = LivingS.now()
	local w = Living.theme(t)
	local h = LivingS.page(data)
	local c = LivingS.card(data)
	local hourly = Income.hourly(data)
	local on, s, e = Living.ruleWindow(t)
	local ruleId = Living.rule(if on then t else s)
	local info = Living.ruleInfo(ruleId)
	local prize = Wardrobe.get(cardWeek(c).prize)
	local spot = CurioList.byId[w.spotlight]
	local found = foundSet(h)
	local stamps = {}
	for _, st in Living.Stamps do
		local n = 0
		for key, v in c.stamps do
			if v == true and (key == st.kind or string.sub(key, 1, #st.kind + 1) == st.kind .. ":") then
				n += 1
			end
		end
		local key = Living.stampKey(st.kind, t)
		table.insert(stamps, { kind = st.kind, name = st.name, line = st.line, daily = st.daily, today = key ~= nil and c.stamps[key] == true, n = n })
	end
	return {
		ok = true,
		enabled = Living.enabled(),
		hourly = hourly,
		week = { id = w.id, name = w.name, line = w.line, glyph = w.glyph, endsIn = Living.weekEnds(t) - t },
		hunt = {
			one = w.hunt.one,
			many = w.hunt.many,
			glyph = w.hunt.glyph,
			total = Living.huntCount(),
			found = foundList(h),
			done = h.done,
			shared = h.shared,
			where = Living.whereLeft(h.day, found),
			piece = Living.pieceGilt(hourly),
			reward = Living.huntGilt(hourly),
			endsIn = Living.dayEnds(t) - t,
		},
		rule = { id = ruleId, name = info.name, line = info.line, glyph = info.glyph, on = on, startsIn = s - t, endsIn = e - t },
		card = {
			count = count(c),
			need = Living.need(),
			stamps = stamps,
			won = c.prize,
			gilt = Living.prizeGilt(hourly),
			prize = if prize then { id = prize.id, name = prize.name, kind = prize.kind, kindName = Wardrobe.KindNames[prize.kind], rarity = prize.rarity, line = prize.line, style = prize.style, owned = data.owned[prize.id] == true } else nil,
		},
		spotlight = { id = w.spotlight, name = if spot then spot.name else w.spotlight, rarity = if spot then spot.rarity else nil, boost = Living.spotlightBoost(), held = LivingS.holds(data, w.spotlight) },
		fund = LivingS.fundState(player),
		regulars = LivingS.regulars(player, data),
	}
end

---------------------------------------------------------------------------------------------------
-- (Build 140) Friends compared: your collection beside each friend's here
---------------------------------------------------------------------------------------------------
local function brainrotsOf(data: Profiles.Data): ({ [string]: number }, number, number)
	local held: { [string]: number } = {}
	local kinds, stars = 0, 0
	for _, id in BrainrotList.all() do
		local n = LivingS.holds(data, id)
		if n > 0 then
			held[id] = n
			kinds += 1
			stars += BrainrotList.stars(n)
		end
	end
	return held, kinds, stars
end

function LivingS.compare(player: Player, data: Profiles.Data): { [string]: any }
	local mine, kinds, stars = brainrotsOf(data)
	local out = {}
	for _, other in Friends.inServer(player) do
		local od = Profiles.get(other)
		if od then
			local theirs, tk, ts = brainrotsOf(od)
			local theyHave, youHave = {}, {}
			for id in theirs do
				if not mine[id] then
					table.insert(theyHave, id)
				end
			end
			for id in mine do
				if not theirs[id] then
					table.insert(youHave, id)
				end
			end
			table.sort(theyHave, CurioList.compare)
			table.sort(youHave, CurioList.compare)
			local function named(list: { string }): { { [string]: any } }
				local named = {}
				for k = 1, math.min(6, #list) do
					local cur = CurioList.byId[list[k]]
					table.insert(named, { id = list[k], name = if cur then cur.name else list[k], rarity = if cur then cur.rarity else nil })
				end
				return named
			end
			table.insert(out, {
				userId = other.UserId,
				name = Names.of(other),
				kinds = tk,
				stars = ts,
				hunt = #foundList(LivingS.page(od)),
				theyHave = named(theyHave),
				theyHaveCount = #theyHave,
				youHave = named(youHave),
				youHaveCount = #youHave,
			})
		end
	end
	table.sort(out, function(a, b)
		return a.name < b.name
	end)
	return { ok = true, mine = { kinds = kinds, stars = stars, total = #BrainrotList.all() }, friends = out }
end

---------------------------------------------------------------------------------------------------
-- Start
---------------------------------------------------------------------------------------------------
local function onAsk(player: Player, r: any): any
	local data = Profiles.get(player)
	if not data then
		return { ok = false, why = "One moment: the house is still opening your ledger." }
	end
	local msg = RemoteGuard.message(r, 2)
	local op = if msg then RemoteGuard.oneOf(msg.op, { state = true, compare = true, gifts = true, gift = true }) else nil
	if op == "state" then
		return LivingS.state(player, data)
	elseif op == "compare" then
		return LivingS.compare(player, data)
	elseif op == "gifts" then
		return LivingS.gifts(player, data)
	elseif op == "gift" then
		local id = RemoteGuard.number((msg :: any).userId, 1, 2 ^ 52, true)
		if not id then
			return { ok = false, why = "Choose a friend." }
		end
		return LivingS.sendGift(player, data, id)
	end
	return { ok = false, why = "That isn't something the house does today." }
end

function LivingS.start()
	livingEvent = Remotes.event("Living")
	RemoteGuard.invoke(Remotes.func("LivingAsk"), "livingAsk", onAsk)
	fundRoll()
	fundSync()
	Players.PlayerAdded:Connect(function()
		task.defer(fundSync)
	end)
	Players.PlayerRemoving:Connect(function()
		task.defer(function()
			if not fund.done and fund.points > 0 and fund.points >= fundTarget() then
				fundFill()
			else
				fundSync()
			end
		end)
	end)
	task.spawn(function()
		while true do
			pcall(LivingS.step)
			task.wait(0.3)
		end
	end)
	task.spawn(function()
		while true do
			pcall(LivingS.ruleTick)
			pcall(fundRoll)
			task.wait(10)
		end
	end)
end

return LivingS
