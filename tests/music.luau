-- The music on its own: what's on each list, a song landing on GO, one that won't load, and the way
-- from one place to the next.
-- lune run tests/music.luau
local Load = require("./load")
local check = Load.check
local Music = Load.module("src/client/Fx/Music")
local Config = Load.module("src/shared/Config")

local function run(list, seconds, go)
	local left = go
	for _ = 1, math.floor(seconds * 20 + 0.5) do
		Load.clock += 0.05
		left = if left then left - 0.05 else nil
		Music.step(list, 0.05, 0, left)
	end
	return (Music.peek())
end

local _, lists = Music.peek()
local ids, twice, count = {}, {}, 0
for name, list in lists do
	for _, t in list do
		count += 1
		if ids[t.id] then
			table.insert(twice, name .. " " .. t.id)
		end
		ids[t.id] = true
		if name == "arena" and not (t.drop and t.drop > Config.Round.lookTime) then
			table.insert(twice, "no room before the drop: " .. t.id)
		end
		if not (t.volume > 0.05 and t.volume < 0.6) then
			table.insert(twice, "a strange loudness: " .. t.id)
		end
	end
end
check("every song once, and every fight song with room before its drop", #twice == 0 and count >= 20, table.concat(twice, ", "))

local p = run("wait", 4)
check("waiting: a song, all the way up", p and p.list == "wait" and p.up == 1 and p.sound.Volume > 0)
for k = 1, #lists.arena + 1 do
	run("wait", 2)
	p = run("arena", Config.Round.lookTime, Config.Round.lookTime)
	local off = p.sound.PlayedTo - p.track.drop
	if k == 1 or math.abs(off) > 0.1 then
		check("a fight's song comes in on GO", math.abs(off) < 0.1 and p.up == 1, off)
	end
end
run("wait", 2)
p = run("arena", 0.05)
check("into a fight that has begun: a few seconds before it all comes in", math.abs(p.track.drop - p.sound.PlayedTo - 3) < 0.2, p.track.drop - p.sound.PlayedTo)
run("arena", 3)
local full = p.sound.Volume
Music.duck(0.8, 2)
run("arena", 0.5)
local quiet = p.sound.Volume
run("arena", 4)
check("it steps back for something big, and comes up again", quiet < full * 0.25 and math.abs(p.sound.Volume - full) < 0.001)

-- One that never comes.
Load.deaf = true
local first = run("waltz", 2).track.id
check("nothing yet: not a sound out of place", Music.peek().up == 0)
run("waltz", 5.8)
Load.deaf = false
p = run("waltz", 3)
check("a song that won't load gives way to one that will", p.track.id ~= first and p.up == 1, p.track.id)
for _, t in lists.arena do
	Music.refuse(t.id)
end
run("wait", 2)
p = run("arena", 3, 6)
check("none of them will: the spare one plays", p ~= nil and not ids[p.track.id] and p.up == 1)
Load.done()
