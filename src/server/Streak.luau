--!strict
-- The daily streak: a guest who comes to the house on consecutive days (UTC) keeps a streak, and
-- every Gilt they earn counts for a little more while it lasts (5% more a day, up to 30% from the
-- seventh day on); a day missed starts it again at one. At three, seven, fourteen and thirty days
-- in a row, and every thirty after, the house gives a gift of Gilt (once each time the streak
-- reaches it; never Gems, which come only from Robux, the owner's gift or a trade). Everything is
-- the server's own clock and record; a guest's screen is told their streak
-- (the attributes "Streak" and "StreakBoost", in whole percent) and, on their first visit of a
-- day, how it stands.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Fortune = require(ReplicatedStorage.Shared.Fortune)
local Analytics = require(script.Parent.Analytics)
local Gilt = require(script.Parent.Gilt)
local Income = require(script.Parent.Income)
local Profiles = require(script.Parent.Profiles)

local Streak = {}

Streak.PER_DAY = 0.05
Streak.MOST = 0.30
-- The Gilt gifts (paid exactly, outside the day's soft cap), and every thirty days past thirty.
Streak.GIFTS = { [3] = 200, [7] = 600, [14] = 1200, [30] = 2400 } :: { [number]: number }
Streak.EVERY_THIRTY = 2400
-- (Build 129) ...or, if more, this many hours of the guest's own earning (shared/Income): the
-- gifts were a few hundred Gilt at a time when a haul pays tens of thousands.
Streak.GIFT_HOURS = { [3] = 1, [7] = 3, [14] = 6, [30] = 12 } :: { [number]: number }
Streak.EVERY_THIRTY_HOURS = 12
-- (Build 129) A streak that broke can be kept, on the day it broke only: for Gems (which come only
-- from Robux), at this price for a streak of `n` days, between the two figures.
Streak.RESTORE_BASE = 10
Streak.RESTORE_PER_DAY = 2
Streak.RESTORE_MOST = 99
Streak.now = os.time
-- (Build 143) Set by Main: spends `missed` banked rest days to keep a streak (Regulars.useRest);
-- true if it did.
Streak.rest = function(_player: Player, _data: any, _missed: number): boolean
	return false
end

export type Page = { day: number, count: number, best: number, lost: { count: number, day: number }? }

local function today(): number
	return math.floor(Streak.now() / 86400)
end

function Streak.page(data: Profiles.Data): Page
	local d = data :: any
	if type(d.streak) ~= "table" or type(d.streak.day) ~= "number" or type(d.streak.count) ~= "number" then
		d.streak = { day = -1, count = 0, best = 0 }
	end
	d.streak.best = tonumber(d.streak.best) or 0
	return d.streak :: Page
end

-- The Gilt gift for reaching `count` days in a row (0 for none).
function Streak.gift(count: number): number
	local g = Streak.GIFTS[count]
	if g then
		return g
	end
	if count > 30 and count % 30 == 0 then
		return Streak.EVERY_THIRTY
	end
	return 0
end

-- (Build 129) What the gift for `count` days pays this guest: its Gilt at the house's scale, or so
-- many hours of their own earning if more (0 when there's no gift that day).
function Streak.giftFor(data: Profiles.Data, count: number): number
	local g = Streak.gift(count)
	if g <= 0 then
		return 0
	end
	local hours = Streak.GIFT_HOURS[count] or (if count > 30 and count % 30 == 0 then Streak.EVERY_THIRTY_HOURS else 0)
	return Income.hours(data, hours, Fortune.scaled(g))
end

-- (Build 129) The Gems to keep a streak of `n` days that broke.
function Streak.restorePrice(n: number): number
	return math.clamp(Streak.RESTORE_BASE + Streak.RESTORE_PER_DAY * math.floor(n), Streak.RESTORE_BASE, Streak.RESTORE_MOST)
end

-- The next day in a row that brings a gift, after `count`, and how much.
function Streak.nextGift(count: number): (number, number)
	for d = count + 1, count + 30 do
		local g = Streak.gift(d)
		if g > 0 then
			return d, g
		end
	end
	return count + 30, Streak.EVERY_THIRTY
end

-- How much more a guest's Gilt counts for (1 = none): 5% a day after the first, up to 30%.
function Streak.boostFor(count: number): number
	return 1 + math.clamp((count - 1) * Streak.PER_DAY, 0, Streak.MOST)
end

function Streak.mult(player: Player): number
	local data = Profiles.get(player)
	if not data then
		return 1
	end
	local p = Streak.page(data)
	-- (Only today's streak counts: one from days ago has lapsed.)
	if p.day < today() - 1 then
		return 1
	end
	return Streak.boostFor(p.count)
end

local function publish(player: Player, p: Page)
	player:SetAttribute("Streak", if p.count > 0 then p.count else nil)
	player:SetAttribute("StreakBoost", if p.count > 1 then math.floor((Streak.boostFor(p.count) - 1) * 100 + 0.5) else nil)
end

-- A guest arrives (or the day turns while they're here): the streak moves on a day, or starts
-- again; the day's gift, once.
function Streak.arrive(player: Player, data: Profiles.Data)
	local p = Streak.page(data)
	local now = today()
	if p.day == now then
		publish(player, p)
		return
	end
	local broke = p.count > 0 and p.day < now - 1
	local was = p.count
	-- (Build 143) Days missed, covered by rest days the guest banked as a regular (Regulars).
	local rested = 0
	if broke and was >= 2 then
		local missed = now - p.day - 1
		if Streak.rest(player, data, missed) then
			broke = false
			rested = missed
		end
	end
	if p.day == now - 1 or rested > 0 then
		p.count += 1
	else
		p.count = 1
	end
	-- (Build 129) A streak of two days or more that broke can be kept today, for Gems.
	p.lost = if broke and was >= 2 then { count = was, day = now } else nil
	p.day = now
	p.best = math.max(p.best, p.count)
	local gift = Streak.giftFor(data, p.count)
	local paid = if gift > 0 then Gilt.give(player, data, gift, "Daily streak") else 0
	publish(player, p)
	local giftAt = Streak.nextGift(p.count)
	local giftGilt = Streak.giftFor(data, giftAt)
	Remotes.event("Empire"):FireClient(player, {
		op = "streak",
		count = p.count,
		best = p.best,
		boost = math.floor((Streak.boostFor(p.count) - 1) * 100 + 0.5),
		next = math.floor((Streak.boostFor(p.count + 1) - 1) * 100 + 0.5),
		gift = paid,
		broke = broke,
		rested = if rested > 0 then rested else nil,
		giftAt = giftAt,
		giftGilt = giftGilt,
		lost = if p.lost then p.lost.count else nil,
		restore = if p.lost then Streak.restorePrice(p.lost.count) else nil,
	})
end

-- (Build 129) Keeps a streak that broke (today only), for its price in Gems. The guest's screen
-- names nothing but the wish: the streak, the day and the price are the server's.
function Streak.restore(player: Player): { [string]: any }
	local data = Profiles.get(player)
	if not data then
		return { ok = false, why = "One moment: the house is still opening your ledger." }
	end
	local p = Streak.page(data)
	local lost = p.lost
	if type(lost) ~= "table" or lost.day ~= today() or p.day ~= today() then
		p.lost = nil
		return { ok = false, why = "There's no streak to keep today." }
	end
	local price = Streak.restorePrice(lost.count)
	local d = data :: any
	local gems = tonumber(d.gems) or 0
	if gems < price then
		return { ok = false, why = string.format("Keeping it is %d Gems: %d more to go.", price, price - gems), short = price - gems, price = price }
	end
	d.gems = gems - price
	Analytics.sink(player, "Gems", price, d.gems, "Streak kept")
	p.count = lost.count + 1
	p.best = math.max(p.best, p.count)
	p.lost = nil
	publish(player, p)
	Gilt.changed(player)
	return { ok = true, count = p.count, price = price, boost = math.floor((Streak.boostFor(p.count) - 1) * 100 + 0.5) }
end

function Streak.start()
	Profiles.Loaded:Connect(function(player: Player, data: Profiles.Data)
		Streak.arrive(player, data)
	end)
	for _, player in Players:GetPlayers() do
		local data = Profiles.get(player)
		if data then
			Streak.arrive(player, data)
		end
	end
	-- (A guest here as the day turns: tomorrow's streak, then and there.)
	task.spawn(function()
		local seen = today()
		while true do
			task.wait(30)
			if today() ~= seen then
				seen = today()
				for _, player in Players:GetPlayers() do
					local data = Profiles.get(player)
					if data then
						Streak.arrive(player, data)
					end
				end
			end
		end
	end)
end

return Streak
