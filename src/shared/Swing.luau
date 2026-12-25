--!strict
-- Who is in the way of a swing, as plain geometry. The server decides every hit by this, and the
-- swinger's own screen asks the same thing, so what it shows as the swing lands is what's coming.

local Config = require(script.Parent.Config)
local Room = require(script.Parent.Room)

local Swing = {}

-- `more`: how much further than its reach still counts (less than nothing: only what's certain).
function Swing.meets(weapon: string, feet: Vector3, look: Vector3, at: Vector3, more: number?): boolean
	local w = Config.Weapons[weapon] or Config.Weapons.Bat
	local x, z = at.X - feet.X, at.Z - feet.Z
	local far = math.sqrt(x * x + z * z)
	if far > w.reach + (more or 0) or math.abs(at.Y - feet.Y) > Config.Contest.height then
		return false
	end
	-- (Right on top of you is in front of you.)
	return (far < 3 or (x * look.X + z * look.Z) / far >= w.cone) and Room.sees(feet, at)
end

return Swing
