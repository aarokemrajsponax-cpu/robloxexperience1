--!strict
-- Trying a weapon or a power that's sold for Robux, for one round, once ever (Config.Try): who may, and which.

local Config = require(script.Parent.Config)
local Products = require(script.Parent.Products)
local T = Config.Try

local Try = {}

-- (What of a save it goes by.)
export type Kept = {
	step: number,
	rides: number,
	weapons: { [string]: boolean },
	abilities: { [string]: boolean },
	tries: { [string]: boolean },
	trying: string,
	triedAt: number,
}

-- What it is, if it's one that can be tried at all.
function Try.kind(name: string): string?
	if not T.on or not table.find(T.things, name) then
		return nil
	end
	return if Config.Weapons[name] then "weapon" elseif Config.Abilities[name] then "ability" else nil
end

function Try.name(name: string): string
	local x: { name: string }? = Config.Weapons[name] or Config.Abilities[name]
	return if x then x.name else name
end

function Try.owns(save: Kept, name: string): boolean
	return save.weapons[name] == true or save.abilities[name] == true
end

function Try.can(save: Kept, name: string): boolean
	local kind = Try.kind(name)
	local item = if kind then Products.selling(kind, name) else nil
	return item ~= nil
		and item.product > 0
		and save.step == 0
		and save.rides >= T.rides
		and save.trying == ""
		and not Try.owns(save, name)
		and not save.tries[name]
		and (next(save.tries) == nil or save.rides - save.triedAt >= T.rest)
end

-- The one to offer them now, if any.
function Try.offer(save: Kept): string?
	for _, name in T.things do
		if Try.can(save, name) then
			return name
		end
	end
	return nil
end

-- What they go into the round with, when they've been lent something for it: a weapon in place of their own;
-- a power on a free button, or on the last one if there's none.
function Try.with(lent: string?, weapon: string, slots: { string }): (string, { string })
	local kind = if lent then Try.kind(lent) else nil
	if not lent or not kind then
		return weapon, slots
	elseif kind == "weapon" then
		return lent, slots
	end
	local mine = table.clone(slots)
	for k = 1, Config.Slots do
		mine[k] = mine[k] or ""
	end
	mine[table.find(mine, "") or Config.Slots] = lent
	return weapon, mine
end

return Try
