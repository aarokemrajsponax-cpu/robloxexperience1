--!strict
-- What the owner has put on for everyone: money or luck worth more, until a time. Read from the
-- attributes on ReplicatedStorage.Party, which only the server can set (Services/Party).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Party = {}

export type Kind = "money" | "luck"

-- Times as much, and when it ends (1 and 0: nothing's on).
function Party.running(kind: Kind, now: number): (number, number)
	local f = ReplicatedStorage:FindFirstChild("Party")
	local times = f and f:GetAttribute(kind)
	local to = f and f:GetAttribute(kind .. "To")
	if type(times) == "number" and type(to) == "number" and times > 1 and now < to then
		return times, to
	end
	return 1, 0
end

return Party
