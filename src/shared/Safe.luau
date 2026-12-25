--!strict
-- Runs one part of the game so that a mistake in it stops only that part. It says what went wrong in
-- the Output window: once, not sixty times a second.

local Safe = {}

local said: { [string]: boolean } = {}

function Safe.run(name: string, what: (...any) -> ...any, ...: any): (boolean, any)
	local fine, answer = xpcall(what, function(problem: any): string
		return tostring(problem) .. "\n" .. debug.traceback(nil, 2)
	end, ...)
	if not fine then
		-- (The first line says where: the same one again is no news.)
		local key = name .. ": " .. string.split(tostring(answer), "\n")[1]
		if not said[key] then
			said[key] = true
			warn("[Snatch a Cocoon] Something went wrong in " .. name .. ". The rest carries on.\n" .. tostring(answer))
		end
	end
	return fine, answer
end

-- How many different things have gone wrong so far. (For the tests: it should be none.)
function Safe.count(): number
	local n = 0
	for _ in said do
		n += 1
	end
	return n
end

return Safe
