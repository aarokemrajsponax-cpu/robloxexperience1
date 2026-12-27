--!strict
-- The day's three goals (Shared/Goals), counted by the server from what it saw happen, and paid the
-- moment they're done: there's nothing to claim, so nothing to forget.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Goals = require(ReplicatedStorage.Shared.Goals)
local Awards = require(script.Parent.Awards)
local Bases = require(script.Parent.Bases)
local RoundService = require(script.Parent.RoundService)

local Daily = {}

function Daily.count(player: Player, kind: string, much: number)
	local save = Bases.saveOf(player)
	if not save or much <= 0 then
		return
	end
	local now = Workspace:GetServerTimeNow()
	local day = Goals.day(now)
	local picks = Goals.picks(player.UserId, day)
	if not table.find(picks, kind) then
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

function Daily.start()
	RoundService.onReport = function(player: Player, r: RoundService.Report)
		Daily.count(player, "Play", 1)
		Daily.count(player, "Grab", r.grabs)
		Daily.count(player, "Hits", r.hits)
		Daily.count(player, "Outs", r.outs)
		Daily.count(player, "Hold", r.held)
		Daily.count(player, "Snatch", r.snatched)
		Daily.count(player, "Win", r.won)
		Daily.count(player, "Best", r.best)
		Awards.played(player, r)
	end
	Bases.onHatch = function(player: Player)
		Daily.count(player, "Open", 1)
	end
end

return Daily
