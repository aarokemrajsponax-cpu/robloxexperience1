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
local wrong = {}
local function is(list, id, why)
	if not (lists[list] and lists[list][1].id == id) then
		table.insert(wrong, why)
	end
end
is("base", 1836009208, "home isn't Classic Easter")
is("arena", 1837560230, "the fight isn't Classic Chase")
local CHOIR = { [1836220889] = true, [1836220882] = true, [1836220908] = true }
for _, name in { "garden", "waltz", "storm", "fury" } do
	local seen = {}
	for _, t in lists[name] do
		if not CHOIR[t.id] or not t.to or seen[t.id] then
			table.insert(wrong, name .. " isn't the Miserere: " .. t.id)
		end
		seen[t.id] = true
	end
end
for name, list in lists do
	for _, t in list do
		if not (t.volume > 0.05 and t.volume < 3) then
			table.insert(wrong, "a strange loudness: " .. t.id)
		end
	end
end
check("every place has its own song", #wrong == 0, table.concat(wrong, ", "))

local p = run("wait", 4)
check("waiting: a song, all the way up", p and p.list == "wait" and p.up == 1 and p.sound.Volume > 0)
local drop = lists.arena[1].drop
-- (However long there is to look: with more of it than the song's opening, it waits; with less, it's caught up with.)
local LOOK = 6
p = run("arena", 1.5, LOOK)
check("the fight's song is ready, and waits for its moment", drop < LOOK and p.held and p.sound.Volume == 0 and p.sound.PlayedTo == 0)
do
	local left = LOOK - 1.5
	p = run("arena", left, left)
	check("...and comes in on GO", math.abs(p.sound.PlayedTo - drop) < 0.1 and p.up == 1 and not p.held, p.sound.PlayedTo)
end
for _ = 1, 2 do
	run("wait", 2)
	p = run("arena", Config.Round.lookTime, Config.Round.lookTime)
	check("...every round", math.abs(p.sound.PlayedTo - drop) < 0.1 and p.up == 1, p.sound.PlayedTo)
end
run("wait", 2)
p = run("arena", 2, 3)
check("into a round about to begin: it's caught up with", math.abs(p.sound.PlayedTo - (drop - 1)) < 0.1, p.sound.PlayedTo)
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

-- Her battle: one recording gives way to the next, and each phase begins with its own.
p = run("waltz", 4)
check("Vespera's first phase begins with the opening of it", p.track.id == lists.waltz[1].id and p.up == 1)
run("waltz", lists.waltz[1].to - 4)
p = run("waltz", 3)
check("...one part gives way to the next, before its silence", p.track.id == lists.waltz[2].id and p.up == 1 and p.sound.PlayedTo < 4, p.track.id)
local was = p.sound
p = run("storm", 0.05)
check("the same part in the next phase goes on, and swells", p.sound == was and p.list == "storm" and p.level < lists.storm[1].volume)
p = run("storm", 4)
check("...to its new loudness", math.abs(p.sound.Volume - lists.storm[1].volume) < 0.01, p.sound.Volume)
p = run("fury", 4)
check("...and the last has its own", p.track.id == lists.fury[1].id and p.up == 1)
p = run("dawn", 4)
was = p.sound
p = run("base", 1)
check("beaten: the song from home, and it's still playing when you get there", p.sound == was and p.list == "base")

-- One that never comes.
Load.deaf = true
local first = run("waltz", 2).track.id
check("nothing yet: not a sound out of place", Music.peek().up == 0)
run("waltz", 5.8)
Load.deaf = false
p = run("waltz", 3)
check("a song that won't load gives way to one that will", p.track.id ~= first and p.up == 1, p.track.id)
Music.refuse(lists.arena[1].id)
run("wait", 2)
p = run("arena", 3, 6)
check("it can't be had at all: the spare one plays", p ~= nil and p.track.id ~= lists.arena[1].id and p.up == 1)

-- The sounds.
local Sounds, Book = Load.module("src/client/Fx/Sounds"), Load.module("src/shared/SoundBook")
Sounds.prepare()
local ROCK = { [9047024260] = true, [9047024402] = true, [9047024409] = true }
local bad = {}
for name, b in Book do
	for _, t in b.takes do
		if ROCK[t.id] then
			table.insert(bad, name .. " is a guitar")
		end
		if t.to <= t.from or (t.fade and t.fade > (t.to - t.from) / 2) then
			table.insert(bad, name .. " has no length")
		end
	end
end
check("wins and hatchings are trumpets, and no guitars anywhere", #bad == 0 and Book.fanfare.takes[1].id == 1845463480 and Book.winBig.takes[1].id == 1845463480, table.concat(bad, ", "))
Sounds.play("fanfare")
local tween = Load.tweens[#Load.tweens]
check("a tune cut out of a longer one dies away", tween and tween.on and tween.goal.Volume == 0 and math.abs(tween.info.DelayTime + tween.info.Time - (Book.fanfare.takes[1].to - Book.fanfare.takes[1].from)) < 0.01)
Load.clock += 10
local played = Load.played
Sounds.play("steal")
check("a cocoon out of somebody's hands has a sound of its own", played.steal == 1)
local voices = {}
for name, b in Book do
	for _, list in { b.takes, b.with or {} } do
		for _, t in list do
			if t.id == 6154138774 then
				table.insert(voices, name)
			end
		end
	end
end
check("...and it isn't somebody talking", #voices == 0, table.concat(voices, ", "))
-- Nor does anybody else: the owner wants no made-up voices anywhere in this game.
local fs = require("@lune/fs")
local talkers = {}
local function look(path)
	for _, name in fs.readDir(path) do
		local at = path .. "/" .. name
		if fs.isDir(at) then
			look(at)
		elseif string.match(name, "%.luau$") and string.find(fs.readFile(at), "TextToSpeech", 1, true) then
			table.insert(talkers, at)
		end
	end
end
look("src")
check("nobody in the game talks out loud", #talkers == 0, table.concat(talkers, ", "))
Load.done()
