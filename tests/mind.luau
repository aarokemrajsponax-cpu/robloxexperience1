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
Load.done()
