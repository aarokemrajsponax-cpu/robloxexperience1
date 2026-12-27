--!strict
-- Training levels in, numbers the fight uses out.

local Config = require(script.Parent.Config)

local Stats = {}

export type Levels = { speed: number, strength: number, power: number, grip: number }
export type Stats = {
	run: number, -- studs a second with empty hands
	carry: number, -- times that while holding
	shove: number, -- how far a shove sends people
	hit: number, -- times what a weapon does
	grip: number,
	grab: number, -- seconds to pick something up
}

-- How far along a level is, 0 to 1: quick at first, then slower and slower.
function Stats.far(level: number): number
	return math.sqrt(math.clamp(level, 0, Config.TopLevel) / Config.TopLevel)
end

local function at(range: { number }, level: number): number
	local t = Stats.far(level)
	return range[1] + (range[2] - range[1]) * t
end

function Stats.of(levels: Levels): Stats
	local a = Config.Attributes
	return {
		run = at(a.speed.run, levels.speed),
		carry = at(a.strength.carry, levels.strength),
		shove = at(a.strength.shove, levels.strength),
		hit = at(a.power.hit, levels.power),
		grip = at(a.grip.grip, levels.grip),
		grab = at(a.grip.grab, levels.grip),
	}
end

function Stats.level(level: number): Levels
	return { speed = level, strength = level, power = level, grip = level }
end

-- How many hits of a weapon it takes to knock a cocoon loose from a fresh hold.
function Stats.hitsToBreak(attacker: Stats, holder: Stats, weapon: string?): number
	return math.ceil(holder.grip / (attacker.hit * Config.Weapons[weapon or "Bat"].grip) - 1e-6)
end

return Stats
