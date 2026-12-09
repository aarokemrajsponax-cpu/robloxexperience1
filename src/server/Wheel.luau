--!strict
-- (Build 131) The Gilded Wheel on the server (the prizes and their odds: shared/Wheel).
--
-- A guest's page (data.wheel): the last day (UTC) their free spin was used, how many spins they
-- hold beyond it (earned or from a pack: kept until spun), the day the Commissions' spin was given,
-- and how many spins ever. A spin is asked for by name only: which prize is the server's roll, made
-- with its own random numbers and the odds on the wheel, and paid here before the screen turns.
--
-- The pack ("wheelSpins5") is sold only to a guest whose Roblox settings allow paid random items
-- (Policy.paidRandomAllowed): their screen doesn't offer it, and the purchase is refused here too.
-- Spins already held are always theirs to use.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(ReplicatedStorage.Shared.Wheel)
local Analytics = require(script.Parent.Analytics)
local Gilt = require(script.Parent.Gilt)
local Income = require(script.Parent.Income)
local PlayGifts = require(script.Parent.PlayGifts)
local Policy = require(script.Parent.Policy)
local Profiles = require(script.Parent.Profiles)
local Grants = require(script.Parent.Purchases.Grants)
local Store = require(script.Parent.Purchases.Store)

local Wheel = {}

Wheel.random = Random.new()
Wheel.now = os.time
Wheel.allowed = function(player: Player): boolean
	return Policy.paidRandomAllowed(player)
end
Wheel.PACK = 5 -- spins in a pack
Wheel.MOST = 99 -- spins held at most (a pack past this becomes credit: never lost)
Wheel.GAP = 2 -- seconds between spins (the wheel takes longer to turn anyway)

local lastSpin: { [Player]: number } = {}

type Page = { day: number, extra: number, earnedDay: number, spins: number }

function Wheel.pageOf(data: Profiles.Data): Page
	local d = data :: any
	if type(d.wheel) ~= "table" then
		d.wheel = { day = -1, extra = 0, earnedDay = -1, spins = 0 }
	end
	local w = d.wheel
	w.day = tonumber(w.day) or -1
	w.extra = math.clamp(math.floor(tonumber(w.extra) or 0), 0, Wheel.MOST)
	w.earnedDay = tonumber(w.earnedDay) or -1
	w.spins = math.max(0, math.floor(tonumber(w.spins) or 0))
	return w :: Page
end

local function today(): number
	return Rules.day(Wheel.now())
end

-- The spins a guest can spin now: today's free one (if not used) and those held.
function Wheel.available(data: Profiles.Data): (number, boolean)
	local w = Wheel.pageOf(data)
	local free = w.day ~= today()
	return (if free then 1 else 0) + w.extra, free
end

function Wheel.publish(player: Player, data: Profiles.Data?)
	local d = data or Profiles.get(player)
	if not d then
		return
	end
	local n = Wheel.available(d)
	player:SetAttribute("WheelSpins", n)
end

-- A spin given (finishing all three Evening Commissions: once a day). Returns whether it was.
function Wheel.earn(player: Player, data: Profiles.Data, why: string): boolean
	local w = Wheel.pageOf(data)
	if w.earnedDay == today() then
		return false
	end
	w.earnedDay = today()
	w.extra = math.min(Wheel.MOST, w.extra + 1)
	Analytics.custom(player, "Wheel spin earned", 1, { why = why })
	Wheel.publish(player, data)
	return true
end

-- What a Gilt prize pays this guest.
function Wheel.giltOf(data: Profiles.Data, p: Rules.Prize): number
	return Income.hours(data, (p.minutes or 0) / 60, p.floor or 0)
end

function Wheel.state(player: Player, data: Profiles.Data): { [string]: any }
	local n, free = Wheel.available(data)
	local prizes = {}
	for i, p in Rules.Prizes do
		prizes[i] = {
			id = p.id,
			kind = p.kind,
			name = p.name,
			chance = Rules.chance(i),
			gilt = if p.kind == "gilt" then Wheel.giltOf(data, p) else nil,
			jackpot = p.jackpot,
		}
	end
	local sell = if Wheel.allowed(player) then Store.sellable("wheelSpins5") else nil
	return {
		ok = true,
		spins = n,
		free = free,
		prizes = prizes,
		earned = Wheel.pageOf(data).earnedDay == today(),
		packPrice = if sell then (require(script.Parent.Purchases.Catalog).price(sell)) else nil,
		pack = Wheel.PACK,
	}
end

-- Spins: the free one first, else one held. Pays the prize and says where the wheel stops.
function Wheel.spin(player: Player, data: Profiles.Data): { [string]: any }
	local now = os.clock()
	if lastSpin[player] and now - lastSpin[player] < Wheel.GAP then
		return { ok = false, why = "The wheel's still turning." }
	end
	local w = Wheel.pageOf(data)
	local free = w.day ~= today()
	if not free and w.extra <= 0 then
		return { ok = false, why = "No spins left today: a free one tomorrow, and one more for all three Evening Commissions.", none = true }
	end
	lastSpin[player] = now
	local i = Rules.pick(Wheel.random:NextNumber())
	local p = Rules.Prizes[i]
	local out: { [string]: any } = { ok = true, i = i, id = p.id, kind = p.kind, name = p.name, jackpot = p.jackpot }
	if p.kind == "gilt" then
		out.gilt = Gilt.give(player, data, Wheel.giltOf(data, p), "Gilded Wheel")
	elseif p.kind == "xp" then
		out.xp = PlayGifts.addXp(player, p.xp or 0)
	elseif p.kind == "overtime" then
		if PlayGifts.overtime(player, data, p.mult or 2, p.seconds or 600) then
			out.mult, out.seconds = p.mult, p.seconds
		else
			-- (A stronger boost on the squad already: its worth in Gilt, never nothing.)
			out.kind = "gilt"
			out.gilt = Gilt.give(player, data, Income.hours(data, (p.seconds or 600) / 3600 * (p.mult or 2), 30000), "Gilded Wheel")
		end
	elseif p.kind == "box" then
		local ok, got = pcall(PlayGifts.openBox, player, data, p.box or "gilded")
		if ok and got then
			out.result = got
		else
			-- (The box wouldn't open: its worth in Gilt instead, never nothing.)
			out.kind = "gilt"
			out.gilt = Gilt.give(player, data, Income.hours(data, 0.5, 50000), "Gilded Wheel")
		end
	end
	if free then
		w.day = today()
	else
		w.extra -= 1
	end
	w.spins += 1
	out.free = free
	out.spins = Wheel.available(data)
	Analytics.custom(player, "Wheel spin", i, { prize = p.id, free = free })
	Wheel.publish(player, data)
	PlayGifts.pushed(player)
	return out
end

function Wheel.ask(player: Player, r: { [string]: any }): { [string]: any }
	local data = Profiles.get(player)
	if not data then
		return { ok = false, why = "One moment: the house is still opening your ledger." }
	end
	if r.op == "wheelSpin" then
		return Wheel.spin(player, data)
	elseif r.op == "wheelBuy" then
		if not Wheel.allowed(player) then
			return { ok = false, why = "Spin packs aren't available on your account. The free spins are yours every day." }
		end
		local ok, why = Store.prompt(player, "wheelSpins5", "wheel")
		return { ok = ok, why = why, prompted = ok }
	end
	return Wheel.state(player, data)
end

-- The pack: five spins, kept until spun.
local function grant(ctx: Grants.Context)
	local w = Wheel.pageOf(ctx.data)
	local n = tonumber((ctx.product.Reward :: any).Spins) or Wheel.PACK
	w.extra = math.min(Wheel.MOST, w.extra + n)
	local player, data = ctx.player, ctx.data
	ctx:after(function()
		Wheel.publish(player, data)
		PlayGifts.pushed(player)
	end)
end

function Wheel.register()
	Grants.register("wheelSpins", grant)
	Store.eligibility.wheelSpins5 = function(player: Player, data: Profiles.Data): (boolean, string?)
		if not Wheel.allowed(player) then
			return false, "Spin packs aren't available on your account."
		end
		if Wheel.pageOf(data).extra + Wheel.PACK > Wheel.MOST then
			return false, "You hold plenty of spins already: spin those first."
		end
		return true, nil
	end
end

function Wheel.start()
	local Players = game:GetService("Players")
	Players.PlayerRemoving:Connect(function(player)
		lastSpin[player] = nil
	end)
	task.spawn(function()
		while true do
			for _, p in Players:GetPlayers() do
				pcall(Wheel.publish, p, nil)
			end
			task.wait(10)
		end
	end)
end

return Wheel
