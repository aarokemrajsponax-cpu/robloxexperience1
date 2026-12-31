--!strict
-- Out loud: Orin's voice, and the one that calls the battle. Both are Roblox's own text-to-speech, so there's
-- nothing to record or upload, and anything either of them could ever say can be said.
-- What's written is always on the screen as well: with the voices off, or on something that can't do them, or
-- while a line's still on its way, nothing's missing. A line that would come too late is never said at all.

local SoundService = game:GetService("SoundService")
local Music = require(script.Parent.Music)

local Voice = {}

Voice.on = true -- (Settings)
Voice.volume = 1 -- (with the sounds: Settings again)

-- (Roblox's own numbers for its voices: a British man, and the host of a show.)
type Who = { id: string, pitch: number, speed: number, loud: number }
local WHO: { [string]: Who } = {
	Orin = { id = "1", pitch = 1.5, speed = 1.12, loud = 1 },
	Host = { id = "11", pitch = 0, speed = 1.18, loud = 1.1 },
}
local LATE = { Orin = 1.6, Host = 0.35 } :: { [string]: number } -- not said at all if it isn't ready this soon
local KEEP = 32 -- lines of each that are kept, to be said again without asking for them again
local MOST = 280 -- letters
local AGAIN = 60 -- one that couldn't be had may be asked for again after this long

type Line = { voice: any, wire: any, text: string, ready: boolean, bad: boolean, used: number }
type Mouth = { who: Who, lines: { [string]: Line }, count: number, now: Line?, rank: number, till: number, turn: number }

local works: boolean? = nil -- nobody's tried yet
local out: any = nil
local mouths: { [string]: Mouth } = {}
local folder: Folder? = nil

local function mouth(name: string): Mouth
	local m = mouths[name]
	if not m then
		m = { who = WHO[name], lines = {}, count = 0, now = nil, rank = 0, till = 0, turn = 0 }
		mouths[name] = m
	end
	return m
end

-- The way out to their speakers.
local function open(): boolean
	if works == nil then
		works = pcall(function()
			local f = Instance.new("Folder")
			f.Name = "Voices"
			local o = Instance.new("AudioDeviceOutput")
			o.Parent = f
			f.Parent = SoundService
			folder, out = f, o
		end)
	end
	return works == true
end

local SIZES: { [string]: string } = { K = " thousand", M = " million", B = " billion", T = " trillion" }
-- As it's said rather than as it's written: no shouting in capitals (they'd be spelt out), no dollar signs.
function Voice.spoken(say: string): string
	local s = string.gsub(say, "<[^>]->", "")
	local function money(n: string, size: string): string
		return n .. (SIZES[size] or "") .. " dollars"
	end
	s = string.gsub(s, "%$([%d%.,]*%d)([KMBT]?)", money :: any)
	s = string.gsub(s, "%u%u+", function(word: string)
		return if word == "VIP" then word else string.lower(word)
	end)
	return string.sub(s, 1, MOST)
end

local function drop(m: Mouth, text: string)
	local l = m.lines[text]
	m.lines[text] = nil
	m.count -= 1
	l.wire:Destroy()
	l.voice:Destroy()
end
-- Lines that aren't wanted any more make room for the ones that are.
local function clear(m: Mouth)
	while m.count >= KEEP do
		local oldest: string? = nil
		for text, l in m.lines do
			if l ~= m.now and (not oldest or l.used < m.lines[oldest].used) then
				oldest = text
			end
		end
		if not oldest then
			return
		end
		drop(m, oldest)
	end
end

local function line(m: Mouth, text: string): Line?
	local had = m.lines[text]
	if had and had.bad and os.clock() - had.used > AGAIN then
		drop(m, text)
	elseif had then
		return if had.bad then nil else had
	end
	if not open() then
		return nil
	end
	clear(m)
	local made: Line? = nil
	works = pcall(function()
		local v = Instance.new("AudioTextToSpeech")
		v.VoiceId = m.who.id
		v.Text = text
		-- (Theirs if that can be had; the voice as it comes if not.)
		pcall(function()
			v.Pitch, v.Speed = m.who.pitch, m.who.speed
		end)
		v.Parent = folder
		local w = Instance.new("Wire")
		w.SourceInstance = v
		w.TargetInstance = out
		w.Parent = v
		made = { voice = v, wire = w, text = text, ready = false, bad = false, used = os.clock() }
	end)
	local l = made
	if l then
		m.lines[text] = l
		m.count += 1
		task.spawn(function()
			local ok, how = pcall(function()
				return l.voice:LoadAsync()
			end)
			if ok and how == Enum.AssetFetchStatus.Success then
				l.ready = true
			else
				-- (Turned down, or too many asked for: it stays written down only.)
				l.bad = true
			end
		end)
	end
	return l
end

-- Asked for ahead of time, so it's there the moment it's wanted.
function Voice.ready(name: string, says: { string })
	if Voice.on and Voice.volume > 0 then
		local m = mouth(name)
		for _, say in says do
			line(m, Voice.spoken(say))
		end
	end
end

local function quiet(m: Mouth)
	m.turn += 1
	local l = m.now
	m.now, m.rank, m.till = nil, 0, 0
	if l then
		pcall(function()
			l.voice:Pause()
		end)
	end
end

function Voice.hush(name: string)
	local m = mouths[name]
	if m then
		quiet(m)
	end
end

-- Said now. `rank`: something that matters more talks over something that matters less; anything else gives way
-- to what's being said already. True if it's going to be (as far as anybody knows yet).
function Voice.say(name: string, say: string, rank: number?): boolean
	if not Voice.on or Voice.volume <= 0 or say == "" then
		return false
	end
	local m, now, much = mouth(name), os.clock(), rank or 1
	if m.now and now < m.till and much < m.rank then
		return false
	end
	local l = line(m, Voice.spoken(say))
	if not l then
		return false
	end
	quiet(m)
	local turn = m.turn
	l.used = now
	m.now, m.rank = l, much
	m.till = now + 1 + #l.text * 0.065
	local function go()
		local ok = pcall(function()
			l.voice.TimePosition = 0
			l.voice.Volume = m.who.loud * Voice.volume
			l.voice:Play()
		end)
		if ok then
			local long = 0.6 + #l.text * 0.062
			m.till = os.clock() + long
			Music.duck(if name == "Host" then 0.35 else 0.45, long)
		end
	end
	if l.ready then
		go()
	else
		task.spawn(function()
			while not l.ready and not l.bad and m.turn == turn and os.clock() - now < LATE[name] do
				task.wait(0.05)
			end
			if m.turn == turn then
				if l.ready and Voice.on then
					go()
				else
					quiet(m)
				end
			end
		end)
	end
	return true
end

-- Is one of them talking?
function Voice.busy(name: string): boolean
	local m = mouths[name]
	return m ~= nil and m.now ~= nil and os.clock() < m.till
end

-- Turned off or down in Settings, there and then.
function Voice.set(on: boolean, volume: number)
	Voice.on, Voice.volume = on, volume
	for _, m in mouths do
		local l = m.now
		if not on or volume <= 0 then
			quiet(m)
		elseif l then
			pcall(function()
				l.voice.Volume = m.who.loud * volume
			end)
		end
	end
end

return Voice
