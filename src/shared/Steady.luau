--!strict
-- Runs one part of a loop so that an error in it can't stop the rest. What went wrong is written in the
-- Output, once every few seconds rather than every frame, and everything else carries on.

local RunService = game:GetService("RunService")

local Steady = {}
Steady.trouble = 0 -- how many times it has happened (the tests want none)

local EVERY = 5
local saidAt: { [string]: number } = {}
local SCREEN = not RunService:IsServer() -- (there, everything run through here is over within its frame)

-- True if it ran to the end.
function Steady.run(name: string, act: (...any) -> ...any, ...: any): boolean
	if SCREEN then
		debug.profilebegin(name) -- (its own bar, by this name, in Roblox's MicroProfiler: see the README)
	end
	-- (Written down as text there and then: not everything that can be thrown is.)
	local ok, why = xpcall(act :: any, function(e: any)
		return debug.traceback(tostring(e), 2)
	end, ...)
	if SCREEN then
		debug.profileend()
	end
	if not ok then
		Steady.trouble += 1
		local now = os.clock()
		if now - (saidAt[name] or -math.huge) >= EVERY then
			saidAt[name] = now
			warn("[Snatch a Cocoon] " .. name .. " went wrong. The rest carries on.\n" .. tostring(why)) -- (Shared/Trouble listens for this)
		end
	end
	return ok
end

return Steady
