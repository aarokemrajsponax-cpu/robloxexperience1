--!strict
-- Starts a holiday's own show on its day, once an hour, with nobody pressing anything (Shared/Holidays says which
-- and when, from the clock alone, so it's the same on every server). Never on top of another one; and the owner can
-- have a server leave it to them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = require(ReplicatedStorage.Shared.Holidays)
local Shows = require(script.Parent.Shows)

local TELL = 60 -- it's announced this long before
local SOON = 12 -- a countdown with less than this left isn't worth joining

local Holidays = {}

local on = true
local had = 0 -- when the last one that has been seen to starts, or started
local wait_ = 0

function Holidays.set(value: boolean)
	on = value
end
function Holidays.on(): boolean
	return on
end

function Holidays.step(dt: number)
	wait_ += dt
	if wait_ < 1 then
		return
	end
	wait_ = 0
	local now = Workspace:GetServerTimeNow()
	local due = if on then Shared.due(now) else nil
	if not due or due.at == had or now < due.at - TELL then
		return
	elseif Shows.on() then
		-- (Another's on. If it's over in time, this one still begins on the dot; a countdown's joined half way, as long
		-- as it isn't midnight yet; and if not, there's the next hour.)
		had = if now > due.at + math.max(0, (Shared.lead(due.id) or 0) - SOON) then due.at else had
		return
	end
	-- (A server that has only just started joins in where everybody else is.)
	had = due.at
	Shows.begin(due.id, due.at, due.seed)
end

return Holidays
