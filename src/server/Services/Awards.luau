--!strict
-- Gives the awards (Shared/Awards): the server looks through what everybody has done, and pays each one
-- once, the moment it's there. Nothing to claim.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Awards_ = require(ReplicatedStorage.Shared.Awards)
local Room = require(ReplicatedStorage.Shared.Room)
local Bases = require(script.Parent.Bases)

local Awards = {}
Awards.EVERY = 2 -- seconds between looks

function Awards.count(player: Player, kind: string, much: number)
	local save = Bases.saveOf(player)
	if save and Awards_.COUNTS[kind] and much > 0 then
		save.counts[kind] = (save.counts[kind] or 0) + much
		Bases.touch(player)
	end
end

-- A round they played, as it ends. (`snatched` and `lastSteals`: Services/RoundService counts them.)
function Awards.played(player: Player, r: { [string]: number })
	local save = Bases.saveOf(player)
	if not save then
		return
	end
	Awards.count(player, "Outs", r.outs or 0)
	Awards.count(player, "Snatch", r.snatched or 0)
	Awards.count(player, "Fire", r.fires or 0)
	Awards.count(player, "LastSteal", r.lastSteals or 0)
	Awards.count(player, Room.map, 1)
	save.counts.Row = if (r.won or 0) > 0 then (save.counts.Row or 0) + 1 else 0
	save.counts.Rows = math.max(save.counts.Rows or 0, save.counts.Row)
end

-- Everything they've earned and not had. Several at once (somebody who played before there were awards)
-- are told of in one go.
function Awards.look(player: Player)
	local save = Bases.saveOf(player)
	if not save then
		return
	end
	local new: { string } = {}
	local pay = 0
	for _, a in Awards_.list do
		if not save.awards[a.id] and Awards_.done(save, a.id) >= a.most then
			save.awards[a.id] = true
			table.insert(new, a.id)
			pay += Awards_.pay(Bases.earns(player))
		end
	end
	if #new > 0 then
		Bases.pay(player, pay)
		Bases.show(player, "awards", { awards = new, amount = pay })
		Bases.touch(player)
	end
end

local wait_ = 0
function Awards.step(dt: number)
	wait_ -= dt
	if wait_ > 0 then
		return
	end
	wait_ = Awards.EVERY
	for _, player in Bases.players() do
		Awards.look(player)
	end
end

return Awards
