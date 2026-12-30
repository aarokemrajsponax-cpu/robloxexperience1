-- How the game gets to know somebody (Shared/Mind): a little at a time, never sure too soon, never for good,
-- and never more than a nudge. lune run tests/mind.luau
local Load = require("./load")
local check = Load.check
local Config = Load.module("src/shared/Config")
local Mind = Load.module("src/shared/Mind")
local Skill = Load.module("src/shared/Skill")
local M = Config.Mind
local function after(what, times, mind)
	mind = mind or Mind.new()
	for _ = 1, times do
		Mind.see(mind, what)
	end
	return mind
end
local new = Mind.new()
check("nobody's taken for anything to begin with", Mind.read(new, "fight") == 0.5 and Mind.read(new, "form") == 0.5 and Mind.push(new) == 0 and math.abs(Mind.gap(new, 1) - 1) < 0.05, Mind.gap(new, 1))
local one = after("waved", 1)
check("once is nothing to go by", Mind.read(one, "listen") > 0.4, Mind.read(one, "listen"))
local steady, was = true, 0.5
for n = 1, 12 do
	local now = Mind.read(after("waved", n), "listen")
	steady = steady and now < was and was - now < 0.12
	was = now
end
check("...again and again, it's a little surer every time", steady and was < 0.2, was)
local turned = after("took", 20, after("waved", 12))
check("...and somebody who changes their mind is seen to have", Mind.read(turned, "listen") > 0.6, Mind.read(turned, "listen"))
local long = after("won", 5000)
check("only so much is ever kept", long.form.n <= M.most and Mind.read(after("lost", 8, long), "form") < 0.6, long.form.n)
-- What it does.
local left, liked = after("looked", 10, after("waved", 6)), after("took", 8)
check("whoever finds their own way hears less from Orin; whoever takes him up on things, no less", Mind.gap(left, 5) > 2 and Mind.gap(liked, 5) < 1, Mind.gap(left, 5) .. " " .. Mind.gap(liked, 5))
check("...somebody who's been here for ages, less again; and it never goes past its limits", Mind.gap(new, 500) > Mind.gap(new, 1) * 1.5 and Mind.gap(after("waved", 99, after("looked", 99, after("won", 99))), 9999) <= M.gap.most and Mind.gap(after("took", 99, after("lost", 99)), 1) >= M.gap.least)
local losing, winning = after("lost", 8), after("won", 8)
check("somebody losing gets an easier time, somebody winning a harder one, by no more than a nudge", Mind.push(losing) < 0 and Mind.push(winning) > 0 and math.abs(Mind.push(after("lost", 99))) <= M.push.most and Mind.push(after("dared", 99, after("straight", 99, after("won", 99)))) <= M.push.most)
local function level(mind, rides)
	return Skill.of({ rides = rides, levels = {}, found = {}, skill = 0, mind = mind })
end
check("...so the same number of battles asks less of one than of the other", level(losing, 20) < level(new, 20) and level(new, 20) < level(winning, 20), level(losing, 20) .. " " .. level(new, 20) .. " " .. level(winning, 20))
check("what they do most comes first", Mind.liking(after("train", 6, after("weapon", 1)), "train") > Mind.liking(after("train", 6, after("weapon", 1)), "weapons") and Mind.liking(new, "train") == 0)
-- His ideas.
local off = Mind.new()
Mind.heard(off, 5, "waved", "weapon")
local once_ = Mind.sick(off, "weapon")
Mind.heard(off, 6, "waved", "weapon")
check("waved away twice, that idea's left alone; and nothing else is", not once_ and Mind.sick(off, "weapon") and not Mind.sick(off, "trick"))
Mind.heard(off, 7, "took", "weapon")
check("...till they show an interest", not Mind.sick(off, "weapon"))
-- Vespera.
local her = Mind.new()
check("Vespera's brought up once they've had a few battles", Mind.may(her, 4) or Mind.may(her, M.her.sure))
Mind.heard(her, 10, "herNo", "boss")
check("...after a no, not for a good while", not Mind.may(her, 11) and not Mind.may(her, 10 + M.her.wait) and Mind.may(her, 10 + M.her.wait * 2))
local sent = Mind.new()
Mind.heard(sent, 10, "waved", "boss")
check("...and sending him off, or leaving him standing, is a no too", sent.her.no == 1 and not Mind.may(sent, 12) and not Mind.sick(sent, "boss"))
check("...and not in the middle of a bad patch", not Mind.may(after("lost", 8), 4))
-- Days, and saves.
local slept = after("waved", 10)
Mind.wake(slept, 100)
local before = Mind.read(slept, "listen")
Mind.wake(slept, 120)
check("three weeks away, and most of it's forgotten", Mind.read(slept, "listen") > before + 0.1 and Mind.read(slept, "listen") < 0.5, before .. " " .. Mind.read(slept, "listen"))
local odd = Mind.tidy({ fight = { v = 0 / 0, n = "x" }, form = { v = 9, n = 1e9 }, likes = { [1] = 2, train = -4, [string.rep("x", 99)] = 1 }, her = 7, day = "no" })
check("whatever's in a save, it comes out sound", odd.fight.v == 0.5 and odd.fight.n == 0 and odd.form.v == 1 and odd.form.n == M.most and odd.likes.train == 0 and odd.likes[1] == nil and odd.her.no == 0 and Mind.tidy(nil).day == 0)
check("a screen can't say what only the server may", (function()
	local m = Mind.new()
	Mind.heard(m, 5, "won", nil)
	for name in Mind.SCREEN do
		Mind.heard(m, 5, name, nil)
	end
	Mind.heard(m, 5, "nonsense", nil)
	return m.form.n == 0 and m.fight.n == 0 and m.bold.n == 0 and Mind.push(m) == 0
end)())
-- After other people's, or looking after their own.
local Economy = Load.module("src/shared/Economy")
local Pets = Load.module("src/shared/Pets")
local function fought(times, hits, knocks, held, mind)
	mind = mind or Mind.new()
	for _ = 1, times do
		Mind.fought(mind, hits, knocks, held)
	end
	return mind
end
local hunter, keeper = fought(6, 14, 3, 6), fought(6, 1, 0, 60)
check("somebody who goes after people, and somebody who holds on: a few battles, and it's plain which", Mind.way(hunter) == "hunter" and Mind.way(keeper) == "keeper" and Mind.way(new) == nil, Mind.read(hunter, "hunt") .. " " .. Mind.read(keeper, "hunt"))
check("...one battle isn't enough to say, and a battle where nothing happened says nothing", Mind.way(fought(1, 14, 3, 6)) == nil and Mind.way(fought(1, 1, 0, 60)) == nil and fought(5, 0, 0, 0).hunt.n == 0)
check("...a bit of both is neither, and they can change", Mind.way(fought(12, 6, 1, 36)) == nil and Mind.way(fought(20, 1, 0, 60, fought(6, 14, 3, 6))) == "keeper")
check("...and it's nothing to do with how hard the computer players are", Mind.push(hunter) == 0 and Mind.push(keeper) == 0 and level(hunter, 20) == level(keeper, 20))
-- The pets they pick.
local cats = Mind.new()
Mind.fond(cats, "cat")
check("one pet picked is no favourite", Mind.favourite(cats) == nil and Mind.favourite(new) == nil)
Mind.fond(cats, "cat")
Mind.fond(cats, "cat")
Mind.fond(cats, "dog")
check("...again and again the same sort is", Mind.favourite(cats) == "cat", Mind.favourite(cats))
for _, kin in { "dog", "bear", "bird", "sea", "night" } do
	Mind.fond(cats, kin)
end
check("...and one of everything isn't", Mind.favourite(cats) == nil, Mind.favourite(cats))
local nobody = {}
for _, pet in Pets.list do
	if not Pets.kin[pet.id] then
		table.insert(nobody, pet.id)
	end
end
check("every pet's some sort of animal", #nobody == 0, table.concat(nobody, " "))
-- What it does with that: which is talked of, and never what comes out.
local function saver(mind)
	return { mind = mind, abilities = {}, weapons = { Bat = true }, pets = {}, found = {}, spaces = 6, stars = 0, levels = { speed = 2, strength = 2, power = 2, grip = 2 }, rides = 10, won = 4 }
end
local plain, trains, fights = Economy.next(saver(new)), Economy.next(saver(after("train", 9))), Economy.next(saver(after("weapon", 9)))
check("what's worth saving for is the cheapest, for somebody nothing's known about", plain ~= nil and Economy.next(saver(nil)).name == plain.name, plain and plain.name)
check("...and whatever they like, never something a lot dearer", trains.price <= plain.price * (1 + M.saves) + 1 and fights.price <= plain.price * (1 + M.saves) + 1, trains.price .. " " .. fights.price .. " " .. plain.price)
for _ = 1, 50 do
	Mind.fond(cats, "cat")
end
local missing = Pets.unmet("cat", {})
check("the one to look out for is of the sort they like", missing ~= nil and Pets.kin[missing.id] == "cat" and Pets.unmet("cat", { [missing.id] = true }) ~= missing)
-- (Every throw of the dice in the server, and what it's thrown with.)
local fs, throws, handed = require("@lune/fs"), 0, {}
local function through(folder)
	for _, name in fs.readDir(folder) do
		local path = folder .. "/" .. name
		if fs.isDir(path) then
			through(path)
		else
			for line in string.gmatch(fs.readFile(path), "[^\n]+") do
				if string.find(line, "Pets.inside(", 1, true) or string.find(line, "Pets.finish(", 1, true) then
					throws += 1
					if string.find(string.lower(line), "mind", 1, true) or string.find(line, "kin", 1, true) or string.find(line, "fond", 1, true) then
						table.insert(handed, path .. ": " .. line)
					end
				end
			end
		end
	end
end
through("src/server")
through("src/shared")
check("...and what comes out of a cocoon has never heard of any of this", throws >= 3 and #handed == 0, throws .. " " .. table.concat(handed, " | "))
-- Saves from before there was any of this.
local old = Mind.tidy({ fight = { v = 0.7, n = 5 }, likes = { train = 2 }, off = {}, her = { no = 1, at = 3 }, day = 9 })
check("a save from before it knew: nothing lost, and nothing assumed", old.fight.v == 0.7 and old.likes.train == 2 and old.her.no == 1 and old.hunt.v == 0.5 and old.hunt.n == 0 and next(old.kin) == nil)
local bad = Mind.tidy({ hunt = { v = 1 / 0, n = -4 }, kin = { [3] = 1, cat = 0 / 0, [string.rep("y", 99)] = 2 } })
check("...and nonsense in the new ones comes out sound", bad.hunt.v >= 0 and bad.hunt.v <= 1 and bad.hunt.n >= 0 and Mind.favourite(bad) == nil and bad.kin[3] == nil)
check("a screen can't say which they are, either", (function()
	for name, s in Mind.SCREEN do
		for _, m in s.moves do
			if m.trait == "hunt" then
				return false
			end
		end
	end
	return true
end)())
Load.done()
