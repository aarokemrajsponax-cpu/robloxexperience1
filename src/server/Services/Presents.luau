--!strict
-- A present for each day somebody plays (Shared/Presents says what): handed over once they're home and have
-- learnt the ropes. It's written down before it's given, so it can't be had twice.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Goals = require(ReplicatedStorage.Shared.Goals)
local Shared = require(ReplicatedStorage.Shared.Presents)
local Bases = require(script.Parent.Bases)
local Season = require(script.Parent.Season)

local Presents = {}

-- Gives them today's, if they haven't had it. True if there was one.
function Presents.give(player: Player): boolean
	local save, now = Bases.saveOf(player), Workspace:GetServerTimeNow()
	if not save or not Shared.due(save.presents, now) then
		return false
	end
	local kept = save.presents
	kept.day = Goals.day(now)
	kept.got += 1
	local present, k = Shared.at(kept.got)
	local money: number? = nil
	if present.cocoon then
		Bases.give(player, present.cocoon, true)
	else
		money = Shared.pay(present, Bases.earns(player))
		Bases.pay(player, money :: number)
	end
	local after = Shared.at(kept.got + 1)
	Bases.show(player, "present", { n = k, cocoon = present.cocoon, money = money, after = after.cocoon or "money" })
	Bases.touch(player)
	return true
end

local wait_ = 0
function Presents.step(dt: number)
	wait_ -= dt
	if wait_ > 0 then
		return
	end
	wait_ = 1
	for _, player in Players:GetPlayers() do
		if Season.settled(player) then
			Presents.give(player)
		end
	end
end

return Presents
