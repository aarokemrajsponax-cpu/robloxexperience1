--!strict
-- (Build 116) The season's currency on the server (shared/Fests): a guest's balance, kept in their
-- own record for the season it belongs to; what the Grand Ballroom's games and the Grand Prix pay
-- in it (at most Fests.DAILY a day); the season turning (when one ends, every balance goes with it:
-- a new season starts everyone at nothing); and the Fest Stall, where it buys outfits, player tags,
-- some auras and trails, and the season's own pieces and brainrot. Everything bought is kept for
-- good. Nothing is paid, and nothing sold, while no season is on.
--
-- A guest's screen reads it from attributes: Workspace FestSeason (the season's id, "" when none),
-- FestEnds (when it ends, UTC), FestNext and FestNextAt (the next one); the guest's own Fests (their
-- balance this season). It hears what was earned on the "Fests" remote ({ op = "earned" }).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Curios = require(ReplicatedStorage.Shared.Curios)
local Fests = require(ReplicatedStorage.Shared.Fests)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Wardrobe = require(ReplicatedStorage.Shared.Wardrobe)
local Profiles = require(script.Parent.Profiles)

local FestService = {}

-- Set by Main: gives a Wardrobe piece (the Shop's own `own`), and a curio (server/Curios).
FestService.ownPiece = function(_player: Player, data: any, item: Wardrobe.Item)
	data.owned[item.id] = true
end
FestService.giveCurio = function(_player: Player, _data: any, _id: string): boolean
	return false
end
-- The clock (the tests move it).
FestService.clock = function(): number
	return os.time()
end

export type Page = { key: string, amount: number, day: number, today: number }

local remote: RemoteEvent? = nil
local current: Fests.Now? = nil

local function today(): number
	local d = Fests.localDate(FestService.clock())
	return Fests.dayNumber(d.year, d.month, d.day)
end

-- The season on now (cached; refreshed by FestService.tick).
function FestService.now(): Fests.Now?
	return current
end

-- A guest's page for the season on now: a page for another (an ended) season is emptied first.
-- Nil with no season on, or no record.
function FestService.page(data: any): Page?
	if type(data) ~= "table" then
		return nil
	end
	local now = current
	if not now then
		return nil
	end
	local p = data.fests
	if type(p) ~= "table" or p.key ~= now.key then
		p = { key = now.key, amount = 0, day = today(), today = 0 }
		data.fests = p
	end
	p.amount = math.max(0, math.floor(tonumber(p.amount) or 0))
	if p.day ~= today() then
		p.day = today()
		p.today = 0
	end
	p.today = math.max(0, math.floor(tonumber(p.today) or 0))
	return p :: Page
end

-- The guest's balance now (0 with no season on).
function FestService.balance(data: any): number
	local p = FestService.page(data)
	return if p then p.amount else 0
end

local function publish(player: Player, data: any?)
	local d = data or Profiles.get(player)
	player:SetAttribute("Fests", if d then FestService.balance(d) else 0)
end
FestService.publish = publish

-- Pays the season's currency for a deed (`key` in Fests.Earn), within the day's most. Returns
-- what was paid (0 with no season on, no record, or the day's most reached).
function FestService.earn(player: Player, key: string, times: number?): number
	local now = current
	local data = Profiles.get(player)
	local each = Fests.Earn[key]
	if not now or not data or not each then
		return 0
	end
	local p = FestService.page(data) :: Page
	local give = math.min(each * math.max(1, math.floor(times or 1)), Fests.DAILY - p.today)
	if give <= 0 then
		return 0
	end
	p.amount += give
	p.today += give
	publish(player, data)
	local r = remote
	if r and player.Parent then
		r:FireClient(player, { op = "earned", n = give, balance = p.amount, season = now.season.id, today = p.today, most = Fests.DAILY })
	end
	return give
end

-- What the Fest Stall sells this season, for a guest: each piece with its price and whether it's
-- theirs, and the season's brainrot.
function FestService.stall(data: any): { [string]: any }
	local now = current
	if not now then
		local nextS, nextAt = Fests.nextAfter(FestService.clock())
		return { ok = true, open = false, next = if nextS then nextS.id else nil, nextAt = nextAt }
	end
	local s = now.season
	local pieces = {}
	for _, item in Wardrobe.all do
		local price = Fests.priceOf(item :: any, s)
		if price and Wardrobe.deliverable(item) then
			table.insert(pieces, {
				id = item.id,
				name = item.name,
				kind = item.kind,
				rarity = item.rarity or (if item.source == "season" then "Limited" else "Uncommon"),
				line = item.line,
				price = price,
				owned = data ~= nil and data.owned ~= nil and data.owned[item.id] == true,
				limited = item.source == "season",
			})
		end
	end
	table.sort(pieces, function(a, b)
		if a.limited ~= b.limited then
			return a.limited
		end
		if a.price ~= b.price then
			return a.price > b.price
		end
		return a.name < b.name
	end)
	local c = Curios.byId[s.brainrot]
	local held = 0
	if data and type(data.curios) == "table" and type(data.curios.items) == "table" then
		held = tonumber(data.curios.items[s.brainrot]) or 0
	end
	return {
		ok = true,
		open = true,
		season = s.id,
		ends = now.ends,
		balance = FestService.balance(data),
		today = (FestService.page(data) or { today = 0 } :: any).today,
		most = Fests.DAILY,
		pieces = pieces,
		brainrot = if c then { id = c.id, name = c.name, line = c.line, price = Fests.BRAINROT_PRICE, owned = held > 0 } else nil,
	}
end

-- Buys a piece (or the season's brainrot) with the season's currency. The price is the house's,
-- never the guest's.
function FestService.buy(player: Player, data: any, id: string): { [string]: any }
	local now = current
	if not now then
		return { ok = false, why = "Nothing is sold for it out of season." }
	end
	if type(data) ~= "table" then
		return { ok = false, why = "Your ledger is still being opened." }
	end
	local s = now.season
	local p = FestService.page(data) :: Page
	if id == s.brainrot then
		local held = 0
		if type(data.curios) == "table" and type(data.curios.items) == "table" then
			held = tonumber(data.curios.items[id]) or 0
		end
		if held > 0 then
			return { ok = false, why = "It's already in your collection." }
		end
		if p.amount < Fests.BRAINROT_PRICE then
			return { ok = false, short = "Fests", why = string.format("Not enough %s: %s more.", s.currency, tostring(Fests.BRAINROT_PRICE - p.amount)) }
		end
		if not FestService.giveCurio(player, data, id) then
			return { ok = false, why = "That isn't ready yet." }
		end
		p.amount -= Fests.BRAINROT_PRICE
		publish(player, data)
		return { ok = true, kind = "brainrot", id = id, spent = Fests.BRAINROT_PRICE, balance = p.amount }
	end
	local item = Wardrobe.get(id)
	local price = if item then Fests.priceOf(item :: any, s) else nil
	if not item or not price or not Wardrobe.deliverable(item) then
		return { ok = false, why = string.format("That isn't sold for %s.", s.currency) }
	end
	if data.owned[item.id] then
		return { ok = false, why = "It's already yours." }
	end
	if p.amount < price then
		return { ok = false, short = "Fests", why = string.format("Not enough %s: %s more.", s.currency, tostring(price - p.amount)) }
	end
	p.amount -= price
	FestService.ownPiece(player, data, item)
	publish(player, data)
	return { ok = true, kind = item.kind, id = item.id, spent = price, balance = p.amount }
end

-- Works out the season on now, and tells every screen when it turns (a season's end empties every
-- balance with it: each guest's page is for its own season's key).
function FestService.tick()
	local now = Fests.now(FestService.clock())
	local was = current
	current = now
	local id = if now then now.season.id else ""
	if Workspace:GetAttribute("FestSeason") ~= id then
		Workspace:SetAttribute("FestSeason", id)
	end
	Workspace:SetAttribute("FestEnds", if now then now.ends else 0)
	local nextS, nextAt = Fests.nextAfter(FestService.clock())
	Workspace:SetAttribute("FestNext", if nextS then nextS.id else "")
	Workspace:SetAttribute("FestNextAt", nextAt or 0)
	if (was and was.key) ~= (now and now.key) then
		for _, player in Players:GetPlayers() do
			publish(player)
		end
	end
end

function FestService.start()
	remote = Remotes.event("Fests") :: any
	FestService.tick()
	Profiles.Loaded:Connect(function(player: Player, data: any)
		publish(player, data)
	end)
	for _, player in Players:GetPlayers() do
		publish(player)
	end
	task.spawn(function()
		while true do
			task.wait(20)
			pcall(FestService.tick)
		end
	end)
end

return FestService
