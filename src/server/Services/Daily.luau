--!strict
-- The day's three goals and the ones after them (Shared/Goals), its Cocoon Road (Shared/Road) and weapon mastery
-- (Shared/Mastery), counted by the server from what it saw happen, and paid the moment they're done: there's nothing to claim, so nothing to forget.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Goals = require(ReplicatedStorage.Shared.Goals)
local Mind = require(ReplicatedStorage.Shared.Mind)
local Mastery = require(ReplicatedStorage.Shared.Mastery)
local Road = require(ReplicatedStorage.Shared.Road)
local Awards = require(script.Parent.Awards)
local Bases = require(script.Parent.Bases)
local RoundService = require(script.Parent.RoundService)

local Daily = {}

-- The one after the day's three. (Winning two running isn't added up: it's however many it is now.)
local function more(player: Player, kind: string, much: number)
	local save = Bases.saveOf(player)
	local goal = if save then Goals.more(save.more, player.UserId) else nil
	if not save or not goal or goal.kind ~= kind then
		return
	end
	local m = save.more
	m.did = math.min(goal.most, if kind == "Row" then much else m.did + much)
	if m.did >= goal.most then
		m.n, m.did, m.done, m.swap = m.n + 1, 0, m.done + 1, 0
		local pay = Goals.morePay(Bases.earns(player))
		Bases.pay(player, pay)
		local gift = Goals.gift(m.done)
		if gift then
			Bases.give(player, gift, true)
		end
		Bases.show(player, "more", { line = goal.line, amount = pay, cocoon = gift, next = Goals.more(m, player.UserId).line })
	end
	Bases.touch(player)
end
-- Another one instead, if it isn't to their liking: once a day, and again once they've finished one. What they'd
-- done of it goes with it.
function Daily.swap(player: Player)
	local save = Bases.saveOf(player)
	local now = Workspace:GetServerTimeNow()
	if save and Goals.swaps(save.more, now) and Goals.over(save.goals, now) then
		save.more.n, save.more.did, save.more.swap = save.more.n + 1, 0, Goals.day(now)
		Bases.touch(player)
	end
end

-- What a round did for the weapon they had in it. (One that was lent isn't theirs to get good with.)
function Daily.used(player: Player, r: RoundService.Report)
	local save = Bases.saveOf(player)
	local points = Mastery.gain(r.weapon, r.hits, r.outs, r.won)
	if not save or not save.weapons[r.weapon] or points <= 0 then
		return
	end
	local was = Mastery.rank(save.mastery[r.weapon])
	save.mastery[r.weapon] = (save.mastery[r.weapon] or 0) + points
	local is = Mastery.rank(save.mastery[r.weapon])
	if is > was then
		local pay = math.ceil(math.max(Config.Goals.least, Bases.earns(player) * Config.Mastery.pay))
		Bases.pay(player, pay)
		Bases.show(player, "mastery", { weapon = r.weapon, rank = is, amount = pay })
	end
	Bases.touch(player)
end

function Daily.count(player: Player, kind: string, much: number)
	local save = Bases.saveOf(player)
	if not save or much <= 0 then
		return
	end
	local now = Workspace:GetServerTimeNow()
	local day = Goals.day(now)
	local picks = Goals.picks(player.UserId, day)
	if Goals.over(save.goals, now) then
		more(player, kind, much)
		return
	elseif not table.find(picks, kind) then
		return
	end
	if save.goals.day ~= day then
		save.goals = { day = day, did = {}, paid = {}, gift = false }
	end
	local kept = save.goals
	if kept.paid[kind] then
		return
	end
	local about = Config.Goals.list[kind]
	kept.did[kind] = math.min(about.most, (kept.did[kind] or 0) + much)
	if kept.did[kind] >= about.most then
		kept.paid[kind] = true
		local pay = Goals.pay(Bases.earns(player))
		Bases.pay(player, pay)
		local done = 0
		for _, name in picks do
			done += if kept.paid[name] then 1 else 0
		end
		Bases.show(player, "goal", { goal = kind, amount = pay, done = done, of = #picks })
		if done == #picks and not kept.gift then
			kept.gift = true
			Bases.give(player, Config.Goals.gift, true)
			Bases.show(player, "goals", { cocoon = Config.Goals.gift })
		end
	end
	Bases.touch(player)
end

-- So many steps along today's road: whatever they pass is theirs.
function Daily.walk(player: Player, steps: number)
	local save = Bases.saveOf(player)
	if not save or steps <= 0 then
		return
	end
	local now = Workspace:GetServerTimeNow()
	local was = Road.steps(save.walk, now)
	local is = math.min(Road.LONG, was + steps)
	if is == was then
		return
	end
	-- (Written down before anything's given, so it can't be had twice.)
	save.walk.day, save.walk.steps = Goals.day(now), is
	for k, stop in Config.Road.stops do
		if stop.at > was and stop.at <= is then
			local money: number? = nil
			if stop.cocoon then
				Bases.give(player, stop.cocoon, true)
			else
				money = Road.pay(stop, Bases.earns(player))
				Bases.pay(player, money :: number)
			end
			Bases.show(player, "road", { n = k, cocoon = stop.cocoon, money = money, last = k == #Config.Road.stops })
		end
	end
	Bases.touch(player)
end

function Daily.start()
	RoundService.onReport = function(player: Player, r: RoundService.Report)
		-- (A round stood through with both hands in your pockets isn't a step, or a round played.)
		if r.grabs > 0 or r.hits > 0 or r.held > 0 then
			Daily.walk(player, Config.Road.round + (if r.won > 0 then Config.Road.win else 0))
			Daily.count(player, "Play", 1)
		end
		Daily.count(player, "Grab", r.grabs)
		Daily.count(player, "Hits", r.hits)
		Daily.count(player, "Outs", r.outs)
		Daily.count(player, "Hold", r.held)
		Daily.count(player, "Snatch", r.snatched)
		Daily.count(player, "Win", r.won)
		Daily.count(player, "Best", r.best)
		Daily.count(player, "Finer", r.finer)
		Daily.count(player, "Double", if r.outs >= 2 then 1 else 0)
		Daily.count(player, "Clean", if r.won > 0 and r.downs == 0 then 1 else 0)
		Awards.played(player, r)
		local save = Bases.saveOf(player)
		if save and r.snatched > 0 then
			Mind.see(save.mind, "tookBack")
		end
		Daily.count(player, "Row", if save then save.counts.Row or 0 else 0)
		Daily.used(player, r)
	end
	Bases.onHatch = function(player: Player)
		Daily.count(player, "Open", 1)
	end
	Bases.more.swap = Daily.swap
end

return Daily
