--!strict
-- Trying a weapon that's sold for Robux, for one round (Config.Try): who may, and which.

local Config = require(script.Parent.Config)
local Products = require(script.Parent.Products)
local T = Config.Try

local Try = {}

-- (What of a save it goes by.)
export type Kept = { step: number, rides: number, weapons: { [string]: boolean }, tries: { [string]: boolean }, trying: string, triedAt: number }

function Try.can(save: Kept, name: string): boolean
	local item = Products.selling("weapon", name)
	return T.on
		and table.find(T.weapons, name) ~= nil
		and item ~= nil
		and item.product > 0
		and save.step == 0
		and save.rides >= T.rides
		and save.trying == ""
		and not save.weapons[name]
		and not save.tries[name]
		and (next(save.tries) == nil or save.rides - save.triedAt >= T.rest)
end

-- The one to offer them now, if any.
function Try.offer(save: Kept): string?
	for _, name in T.weapons do
		if Try.can(save, name) then
			return name
		end
	end
	return nil
end

return Try
