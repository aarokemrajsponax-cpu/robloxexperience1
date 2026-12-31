-- The voices: what's said, when, and what happens where they can't be had. (A pretend one stands in for
-- Roblox's own: whether it sounds right can only be heard.)
-- lune run tests/voice.luau
local Load = require("./load")
local task = require("@lune/task")
Load.clock = 100
local passed, failed = 0, 0
local function check(what, ok, more)
	if ok then
		passed += 1
	else
		failed += 1
		print("FAIL  " .. what .. (if more ~= nil then "  (" .. tostring(more) .. ")" else ""))
	end
end

local made, played, stopped, slow, answer = {}, {}, 0, nil, nil
local OK = { Name = "Success" }
Load.fakes = {
	AudioDeviceOutput = function()
		return { Destroy = function() end }
	end,
	Wire = function()
		return { Destroy = function(self) self.gone = true end }
	end,
	AudioTextToSpeech = function()
		local v = { Volume = 0.5, TimePosition = 0 }
		function v:LoadAsync()
			if slow then
				coroutine.yield()
			end
			if answer == "error" then
				error("too many")
			end
			return answer or Load.roblox.Enum.AssetFetchStatus.Success
		end
		function v:Play()
			table.insert(played, self.Text)
		end
		function v:Pause()
			stopped += 1
		end
		function v:Destroy()
			self.gone = true
		end
		table.insert(made, v)
		return v
	end,
}
local Voice = Load.module("src/client/Fx/Voice")
local Music = Load.module("src/client/Fx/Music")
local ducked = 0
Music.duck = function()
	ducked += 1
end

check("said as you'd say it: no shouting spelt out, no signs", Voice.spoken('<b>WOW!</b> That GIANT made $1.5K for a VIP!') == "wow! That giant made 1.5 thousand dollars for a VIP!", Voice.spoken('<b>WOW!</b> That GIANT made $1.5K for a VIP!'))
check("...money at the end of a line as well", Voice.spoken("It's $250.") == "It's 250 dollars.", Voice.spoken("It's $250."))
check("Orin says something: it's heard, and the music makes room", Voice.say("Orin", "Press PLAY!") and played[1] == "Press play!" and ducked == 1, played[1])
check("...in his own voice", made[1].VoiceId == "1")
check("he moves on: the line before is cut off", Voice.say("Orin", "Go and get it!") and stopped == 1 and played[2] == "Go and get it!")
check("told to be quiet", (function()
	Voice.hush("Orin")
	return stopped == 2 and not Voice.busy("Orin")
end)())
Voice.say("Orin", "Press PLAY!")
check("the same thing again isn't asked for again", #made == 2 and #played == 3, #made)
Load.clock += 20

-- The announcer.
Voice.ready("Host", { "Snatch!", "Stolen!", "Ten seconds!" })
check("what he'll need is asked for beforehand, and isn't heard", #made == 5 and #played == 3 and made[3].VoiceId == "11")
Voice.say("Host", "Ten seconds!", 2)
check("something that matters less doesn't talk over it", not Voice.say("Host", "Snatch!", 1) and played[#played] == "Ten seconds!")
check("...something that matters more does", Voice.say("Host", "Stolen!", 3) and played[#played] == "Stolen!")
Load.clock += 5
check("...and once it's over, anything can be said", not Voice.busy("Host") and Voice.say("Host", "Snatch!", 1) and played[#played] == "Snatch!")

-- When it doesn't come.
Load.clock += 20
answer = Load.roblox.Enum.AssetFetchStatus.Failure
local n = #played
Voice.say("Orin", "Turned down.")
task.wait(0.1)
check("turned down: it's only written, and nothing breaks", #played == n and not Voice.say("Orin", "Turned down."))
answer = "error"
Voice.say("Orin", "Too many at once.")
task.wait(0.1)
check("...or too many asked for", #played == n)
answer = nil
Load.clock += 61
check("...a minute later it's asked for again", Voice.say("Orin", "Too many at once.") and played[#played] == "Too many at once.")
for k = 1, 60 do
	Load.clock += 10
	Voice.say("Orin", "Line number " .. k)
end
local kept = 0
for _, v in made do
	kept += if v.VoiceId == "1" and not v.gone then 1 else 0
end
check("they don't pile up", kept <= 32, kept)

-- What he says, and when.
Load.clock += 60
local Caller = Load.module("src/client/Controllers/Caller")
local all = 0
for _, call in Caller.CALLS do
	for _, s in call.says do
		all += if #s <= 26 then 1 else 100
	end
end
check("the announcer hasn't much to say, and there's room to keep it all", all <= 30, all)
Caller.begin()
n = #made
for k = 1, 400 do
	Load.clock += 0.05
	Caller.step(Load.clock)
	if k == 4 then
		check("...asked for a bit at a time, not all at once", #made - n <= 2, #made - n)
	end
end
n, played = #made, {}
Caller.call("go")
check("a battle begins", played[1] == "Snatch!")
Caller.call("go")
Caller.call("stole")
check("...said once, and nothing small right on top of it", #played == 1, table.concat(played, " "))
Caller.call("robbed")
check("...but he's still busy with that when you're robbed", #played == 1)
Load.clock += 3
Caller.call("robbed")
Caller.call("robbed")
check("...a moment later he isn't, and it's said once", #played == 2 and (played[2] == "Stolen! Get it back!" or played[2] == "They've got your cocoon!"), table.concat(played, " "))
for _, w in { "ten", "three", "two", "one", "won" } do
	Load.clock += 1
	Caller.call(w)
end
check("the last seconds are counted down over anything else", played[#played - 3] == "Three!" and played[#played - 1] == "One!" and #played == 7, table.concat(played, " "))
check("...and nothing had to be asked for by then", #made == n, #made - n)
Load.clock += 10
Caller.begin()
Caller.call("go")
check("the next battle, it's all said again", played[#played] == "Snatch!" and #made == n)

-- Off.
Voice.say("Orin", "Can you hear me?")
Voice.set(false, 1)
n = #played
check("switched off: he stops there and then, and says no more", not Voice.busy("Orin") and not Voice.say("Orin", "Hello?") and #played == n)
Voice.set(true, 0)
check("...the same with the sounds turned right down", not Voice.say("Orin", "Hello?") and #played == n)
Voice.set(true, 0.4)
Voice.say("Orin", "Hello?")
check("...and on again, as loud as the sounds are", played[#played] == "Hello?" and math.abs(made[#made].Volume - 0.4) < 0.01, made[#made].Volume)

print(string.format("%d passed, %d failed", passed, failed))
if failed > 0 then
	error("voice test failed", 0)
end
