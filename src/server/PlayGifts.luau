--!strict
-- (Build 129) The house's gifts for time spent in it (shared/PlayGifts has the ladder). The server
-- counts each guest's minutes in the game today (UTC), from its own clock, and pays each gift once
-- a day when it's asked for and open. A screen names a gift by its place on the ladder and never
-- sends a time, an amount or a box.
--
-- Kept in the guest's record (`playGifts`: the day, the seconds played that day, the gifts taken,
-- by their place as text). Put on the guest for their screen: "PlayGiftSeconds" (every few
-- seconds) and "PlayGiftTaken" (the places taken, "1,2,5").

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ladder = require(ReplicatedStorage.Shared.PlayGifts)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Analytics = require(script.Parent.Analytics)
local Gilt = require(script.Parent.Gilt)
local Income = require(script.Parent.Income)
local Profiles = require(script.Parent.Profiles)
local RemoteGuard = require(script.Parent.RemoteGuard)
local Grants = require(script.Parent.Purchases.Grants)
local Store = require(script.Parent.Purchases.Store)

local PlayGifts = {}

PlayGifts.TICK = 5 -- seconds between counts

-- The clock (a test can set it).
PlayGifts.now = function(): number
	return os.time()
end

-- Set at boot (server/Progress.add, server/Brainrots.overtime, server/LuckyBoxes.open,
-- server/Curios.push): kept as hooks so this module never requires the squad's.
PlayGifts.addXp = function(_player: Player, _xp: number): number
	return 0
end
PlayGifts.overtime = function(_player: Player, _data: Profiles.Data, _mult: number, _seconds: number): boolean
	return false
end
PlayGifts.openBox = function(_player: Player, _data: Profiles.Data, _box: string): { [string]: any }?
	return nil
end
PlayGifts.pushed = function(_player: Player) end

export type Page = { day: number, seconds: number, taken: { [string]: boolean } }

local last: { [Player]: number } = {}

function PlayGifts.pageOf(data: Profiles.Data): Page
	local d = data :: any
	local today = Ladder.day(PlayGifts.now())
	if type(d.playGifts) ~= "table" or d.playGifts.day ~= today then
		d.playGifts = { day = today, seconds = 0, taken = {} }
	end
	local p = d.playGifts
	p.seconds = if type(p.seconds) == "number" and p.seconds == p.seconds then math.max(0, p.seconds) else 0
	p.taken = if type(p.taken) == "table" then p.taken else {}
	return p :: Page
end

-- The places taken today, as the shared module counts them.
local function takenOf(p: Page): { [number]: boolean }
	local out = {}
	for k, v in p.taken do
		local i = tonumber(k)
		if i and v == true then
			out[i] = true
		end
	end
	return out
end

local function takenText(p: Page): string
	local list = {}
	for i in Ladder.Ladder do
		if p.taken[tostring(i)] then
			table.insert(list, tostring(i))
		end
	end
	return table.concat(list, ",")
end

function PlayGifts.publish(player: Player, data: Profiles.Data?)
	local d = data or Profiles.get(player)
	if not d then
		return
	end
	local p = PlayGifts.pageOf(d)
	player:SetAttribute("PlayGiftSeconds", math.floor(p.seconds))
	player:SetAttribute("PlayGiftTaken", takenText(p))
end

-- Counts the time since this guest was last counted (at most a little over a tick, so a long
-- stall never counts as play), into today's page.
function PlayGifts.count(player: Player)
	local data = Profiles.get(player)
	local now = PlayGifts.now()
	local before = last[player]
	last[player] = now
	if not data or not before then
		return
	end
	local p = PlayGifts.pageOf(data)
	p.seconds += math.clamp(now - before, 0, PlayGifts.TICK * 3)
	PlayGifts.publish(player, data)
end

-- What a gift pays this guest now: its Gilt, so many minutes of their own earning (never less
-- than its floor).
function PlayGifts.giltOf(data: Profiles.Data, g: Ladder.Gift): number
	return Income.hours(data, (g.minutes or 0) / 60, g.floor or 0)
end

-- What the guest's screen shows: the ladder with each gift's own figure for them, what's taken,
-- the seconds played today and the shortcut's price.
function PlayGifts.state(_player: Player, data: Profiles.Data): { [string]: any }
	local p = PlayGifts.pageOf(data)
	local gifts = {}
	for i, g in Ladder.Ladder do
		gifts[i] = {
			at = g.at,
			kind = g.kind,
			name = g.name,
			glyph = g.glyph,
			gilt = if g.kind == "gilt" then PlayGifts.giltOf(data, g) else nil,
			taken = p.taken[tostring(i)] == true,
		}
	end
	local sell = Store.sellable("playGiftsAll")
	local left = false
	for i in Ladder.Ladder do
		if not p.taken[tostring(i)] and not Ladder.ready(i, p.seconds) then
			left = true
		end
	end
	return {
		ok = true,
		seconds = math.floor(p.seconds),
		gifts = gifts,
		allPrice = if sell and left then (require(script.Parent.Purchases.Catalog).price(sell)) else nil,
	}
end

-- Opens gift `i` for this guest, if it's open and not taken today. Returns what it gave.
function PlayGifts.claim(player: Player, data: Profiles.Data, i: number): { [string]: any }
	local g = Ladder.Ladder[i]
	if not g then
		return { ok = false, why = "That isn't one of the house's gifts." }
	end
	local p = PlayGifts.pageOf(data)
	if p.taken[tostring(i)] then
		return { ok = false, why = "You've opened that one today. Tomorrow the gifts start again." }
	end
	if not Ladder.ready(i, p.seconds) then
		return { ok = false, why = string.format("It opens in %s.", Ladder.clock(g.at * 60 - p.seconds)), wait = g.at * 60 - p.seconds }
	end
	local out: { [string]: any } = { ok = true, i = i, kind = g.kind, name = g.name }
	if g.kind == "gilt" then
		out.gilt = Gilt.give(player, data, PlayGifts.giltOf(data, g), "Play gift")
	elseif g.kind == "xp" then
		out.xp = PlayGifts.addXp(player, g.xp or 0)
	elseif g.kind == "overtime" then
		if not PlayGifts.overtime(player, data, g.mult or 2, g.seconds or 600) then
			-- (A stronger boost on the squad already: its worth in Gilt instead, never nothing.)
			out.kind = "gilt"
			out.gilt = Gilt.give(player, data, Income.hours(data, (g.seconds or 600) / 3600 * (g.mult or 2), 30000), "Play gift")
		else
			out.mult, out.seconds = g.mult, g.seconds
		end
	elseif g.kind == "box" then
		local got = PlayGifts.openBox(player, data, g.box or "gilded")
		if not got then
			return { ok = false, why = "The box wouldn't open just now: try again in a moment." }
		end
		out.result = got
	end
	p.taken[tostring(i)] = true
	-- (Build 129) Once ever, after ten minutes' gift: the house asks to be favourited (Roblox's own
	-- window, on the guest's screen). Asked once, never again whatever the answer.
	local flags = (data :: any).flags
	if g.at >= 10 and type(flags) == "table" and not flags.favouriteAsked then
		flags.favouriteAsked = true
		out.favourite = true
	end
	Analytics.custom(player, "PlayGift", i, { kind = g.kind, at = g.at })
	PlayGifts.publish(player, data)
	PlayGifts.pushed(player)
	return out
end

local function onAsk(player: Player, r: any): any
	local data = Profiles.get(player)
	if not data then
		return { ok = false, why = "One moment: the house is still opening your ledger." }
	end
	local msg = RemoteGuard.message(r, 4)
	local op = if msg then RemoteGuard.oneOf(msg.op, { state = true, claim = true, buyAll = true }) else nil
	if op == "state" then
		return PlayGifts.state(player, data)
	elseif op == "claim" then
		local i = RemoteGuard.number((msg :: any).i, 1, Ladder.COUNT, true)
		if not i then
			return { ok = false, why = "That isn't one of the house's gifts." }
		end
		return PlayGifts.claim(player, data, i)
	elseif op == "buyAll" then
		local ok, why = Store.prompt(player, "playGiftsAll", "playGifts")
		return { ok = ok, why = why, prompted = ok }
	end
	return { ok = false, why = "That isn't something the gifts do." }
end

-- The shortcut: every minute of today's ladder counted as played (each gift still opened by hand).
local function grant(ctx: Grants.Context)
	local p = PlayGifts.pageOf(ctx.data)
	p.seconds = math.max(p.seconds, Ladder.LAST * 60)
	local player, data = ctx.player, ctx.data
	ctx:after(function()
		PlayGifts.publish(player, data)
		PlayGifts.pushed(player)
	end)
end

-- Registered with the purchases (before the catalog is checked).
function PlayGifts.register()
	Grants.register("playGifts", grant)
	Store.eligibility.playGiftsAll = function(_player: Player, data: Profiles.Data): (boolean, string?)
		local p = PlayGifts.pageOf(data)
		for i in Ladder.Ladder do
			if not p.taken[tostring(i)] and not Ladder.ready(i, p.seconds) then
				return true, nil
			end
		end
		return false, "Every gift is open today already."
	end
end

function PlayGifts.start()
	RemoteGuard.invoke(Remotes.func("PlayGiftAsk"), "playGiftAsk", onAsk)
	Players.PlayerRemoving:Connect(function(player)
		last[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(PlayGifts.TICK)
			for _, p in Players:GetPlayers() do
				pcall(PlayGifts.count, p)
			end
		end
	end)
end

-- (Exposed for a test: the places taken, as numbers.)
PlayGifts.takenOf = takenOf

return PlayGifts
