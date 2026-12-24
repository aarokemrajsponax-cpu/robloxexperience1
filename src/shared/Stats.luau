--!strict
-- Training levels in, numbers the fight uses out.

local Config = require(script.Parent.Config)

local Stats = {}

export type Levels = { speed: number, strength: number, power: number, grip: number }
export type Stats = {
	run: number, -- studs a second with empty hands
	carry: number, -- times that while holding
	shove: number, -- how far a shove sends people
	hit: number, -- grip a hit takes
	grip: number,
	grab: number, -- seconds to pick something up
}

local function at(range: { number }, level: number): number
	local t = math.clamp(level, 0, Config.TopLevel) / Config.TopLevel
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

-- How many hits it takes to knock an object loose.
function Stats.hitsToBreak(attacker: Stats, holder: Stats): number
	return math.ceil(holder.grip / attacker.hit - 1e-6)
end

return Stats
