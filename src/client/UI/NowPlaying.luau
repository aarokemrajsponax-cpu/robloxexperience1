--!strict
-- (Build 136) "Now playing": when a room's next song starts (the owner's own soundtrack, client/
-- Sound's house, jazz and night lists), its name, briefly, as a quiet notice: ♪ and the title. Never
-- more than one a minute, never over an open panel or a table, and never at all with Settings:
-- Sound → Song titles off.

local Sound = require(script.Parent.Parent.Sound)
local State = require(script.Parent.Parent.State)
local Root = require(script.Parent.Root)
local Toast = require(script.Parent.Toast)

local NowPlaying = {}

NowPlaying.GAP = 60 -- seconds between two titles at most
NowPlaying.SECONDS = 3

local lastAt = -math.huge
local lastName: string? = nil

-- (For tests: the last title shown.)
function NowPlaying.last(): string?
	return lastName
end

function NowPlaying.show(name: string)
	if State.get("songTitles") == "Off" or State.get("music") == "Off" then
		return
	end
	if Root.isOpen() or State.seated == true then
		return
	end
	local now = os.clock()
	if now - lastAt < NowPlaying.GAP then
		return
	end
	lastAt = now
	lastName = name
	Toast.show("♪  " .. name, "Now playing", NowPlaying.SECONDS)
end

function NowPlaying.start()
	Sound.NowPlaying:Connect(function(name: string)
		NowPlaying.show(name)
	end)
end

return NowPlaying
