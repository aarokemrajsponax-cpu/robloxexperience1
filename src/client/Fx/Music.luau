--!strict
-- The music: a song for each place, faded from one to the other. The game has three, and they're what
-- people remember it by: Classic Easter at home, Classic Chase in the arena, and Allegri's Miserere for
-- Vespera. All of it is APM's, on Roblox under Roblox's own deal with them, so it may be played in a game.
-- To change a song, change its id. Each was measured: `volume` brings them all to the loudness of their job.
--
-- A fight's song is timed. `drop` is the second it all comes in, and it's started just far enough ahead
-- that it lands on GO.

local ContentProvider = game:GetService("ContentProvider")
local SoundService = game:GetService("SoundService")

local Music = {}

-- `from`: seconds in, where it starts. `to`: where it gives way to the next (the rest is silence).
type Track = { id: number, volume: number, from: number?, to: number?, drop: number? }
-- (On a list with more than one, the first comes first, and then round and round.)
local LISTS: { [string]: { Track } } = {
	-- At home.
	base = { { id = 1836009208, volume = 0.225 } }, -- Classic Easter
	-- Up in the arena, waiting for a round: the chase, held back.
	wait = { { id = 1837560267, volume = 0.16 } }, -- Classic Chase, the other version
	-- The fight. (It runs a little longer than a round does.)
	arena = { { id = 1837560230, volume = 0.24, drop = 4.09 } }, -- Classic Chase
	-- The Monarch's Domain: Gregorio Allegri's Miserere mei, Deus, in three recordings. Waiting for her, then
	-- louder with each of her phases.
	garden = { { id = 1836220908, volume = 0.89, to = 69 }, { id = 1836220889, volume = 0.88, to = 57 } },
	waltz = { { id = 1836220889, volume = 1.25, to = 57 }, { id = 1836220882, volume = 2.25, to = 64 }, { id = 1836220908, volume = 1.26, to = 69 } },
	storm = { { id = 1836220882, volume = 2.5, to = 64 }, { id = 1836220908, volume = 1.41, to = 69 }, { id = 1836220889, volume = 1.4, to = 57 } },
	fury = { { id = 1836220908, volume = 1.58, to = 69 }, { id = 1836220889, volume = 1.56, to = 57 }, { id = 1836220882, volume = 2.8, to = 64 } },
	dawn = { { id = 1836009208, volume = 0.26 } }, -- (she's beaten: the sun's out)
	dust = { { id = 1836220882, volume = 1.4, to = 64 } },
	-- The owner's shows, while one's on over the island.
	tempest = { { id = 1841708244, volume = 0.286, from = 68 } }, -- The Final Battle
	snowfall = { { id = 137108836673204, volume = 0.38, from = 24 } }, -- Dance of the Sugar Plum Fairy (Trailerized)
	cosmos = { { id = 1835713365, volume = 0.315 } }, -- Dark Waltz
	rush = { { id = 1837560230, volume = 0.24 } }, -- Classic Chase
	dance = { { id = 1846368080, volume = 0.268 } }, -- Stadium Rave (A)
}
-- (If a place's own song can't be had, one from the same library.)
local SPARE: { [string]: Track } = {
	base = { id = 1839744286, volume = 0.2 }, -- Tropical Summer
	wait = { id = 9038274387, volume = 0.14 }, -- Next Level
	arena = { id = 1846368080, volume = 0.268 }, -- Stadium Rave (A)
	garden = { id = 1837211641, volume = 0.33 }, -- The Enchanted Forest
	waltz = { id = 1835713365, volume = 0.315 }, -- Dark Waltz
	storm = { id = 137108836673204, volume = 0.38, from = 24 }, -- Dance of the Sugar Plum Fairy (Trailerized)
	fury = { id = 1841708244, volume = 0.286, from = 68 }, -- The Final Battle
	dawn = { id = 134473226821955, volume = 0.56 }, -- Victorious Journey
	dust = { id = 1836980150, volume = 0.51 }, -- Into Dust
	tempest = { id = 1846368080, volume = 0.268 }, -- Stadium Rave (A)
	snowfall = { id = 1837211641, volume = 0.33 }, -- The Enchanted Forest
	cosmos = { id = 1837211641, volume = 0.33 }, -- The Enchanted Forest
	rush = { id = 1846368080, volume = 0.268 }, -- Stadium Rave (A)
	dance = { id = 1837560230, volume = 0.24 }, -- Classic Chase
}

local group = Instance.new("SoundGroup")
group.Name = "Music"
group.Volume = 1
group.Parent = SoundService
Music.group = group
local tone = Instance.new("EqualizerSoundEffect")
tone.HighGain, tone.MidGain, tone.LowGain = 0, 0, 0
tone.Enabled = false
tone.Parent = group

-- (`held`: loaded, and waiting for the moment to begin. `level`: how loud its place wants it, getting there.)
type Playing = { sound: Sound, list: string, track: Track, giveUp: number, up: number, level: number, held: boolean, loaded: boolean, checks: number, checkAt: number }
local playing: Playing? = nil
local WAIT = 8 -- a track that still hasn't loaded after this long is passed over
local IN, OUT = 1.6, 0.9 -- seconds to come up, and to go
local LEAD = 3 -- with nothing to land on, this long before the drop
local fading: { Playing } = {}
local low, deep, lowTo = 0, 0, -math.huge -- how far it has stepped back; how far to; until when

-- Something big is being heard: the music steps back for it, and comes up again after.
function Music.duck(much: number, seconds: number)
	local now = os.clock()
	deep = if now < lowTo then math.max(deep, much) else much
	-- (It's on its way up again as the sound dies away.)
	lowTo = math.max(lowTo, now + seconds * 0.75)
end

-- Knocked out: it's all heard as if from under water, until you're back.
Music.under = false
local depth = 0

local at: { [string]: number } = {}
local bad: { [number]: number } = {} -- those that wouldn't load, and when they may be tried again
local AGAIN = 300
local ready: { [string]: { sound: Sound, track: Track } } = {}

-- The next one on a list that can be had.
local function choose(list: string): Track
	local tracks = LISTS[list]
	for _ = 1, #tracks do
		at[list] = (at[list] or 0) % #tracks + 1
		local track = tracks[at[list]]
		if os.clock() >= (bad[track.id] or 0) then
			return track
		end
	end
	return SPARE[list] or tracks[at[list]]
end

local function make(track: Track): Sound
	local s = Instance.new("Sound")
	s.Name = "Music"
	s.SoundGroup = group
	s.Volume = 0
	s.SoundId = "rbxassetid://" .. track.id
	return s
end

-- Fetches the next song for a list ahead of time, so it's there the moment it's wanted.
function Music.prepare(list: string)
	if ready[list] then
		return
	end
	local track = choose(list)
	local s = make(track)
	s.Parent = SoundService
	ready[list] = { sound = s, track = track }
	task.spawn(function()
		pcall(function()
			ContentProvider:PreloadAsync({ s }, function(_id, status)
				local r = ready[list]
				if status == Enum.AssetFetchStatus.Failure then
					bad[track.id] = os.clock() + AGAIN
					if r and r.sound == s then
						ready[list] = nil
						s:Destroy()
						-- (Another one, then; the spare is the last resort.)
						if track ~= SPARE[list] then
							Music.prepare(list)
						end
					end
				end
			end)
		end)
	end)
end

local untilGo: number? = nil

local function start(list: string)
	local r = ready[list]
	ready[list] = nil
	local track = if r then r.track else choose(list)
	local s = if r then r.sound else make(track)
	local p: Playing = { sound = s, list = list, track = track, giveUp = os.clock() + WAIT, up = 0, level = track.volume, held = false, loaded = false, checks = 3, checkAt = 0 }
	playing = p
	local function here()
		if p.loaded or playing ~= p then
			return
		end
		p.loaded = true
		local drop = track.drop
		if drop and untilGo and untilGo > drop then
			-- (Too soon: it begins when there's just its opening left to go.)
			p.held = true
			s:Pause()
		elseif drop then
			p.checkAt = os.clock() + 0.7
			s.TimePosition = math.max(0, drop - (untilGo or LEAD))
		elseif track.from then
			s.TimePosition = track.from
		end
	end
	s.Loaded:Connect(here)
	s.Ended:Connect(function()
		if playing == p then
			playing = nil
			s:Destroy()
		end
	end)
	s.Parent = SoundService
	s:Play()
	if s.IsLoaded then
		here()
	end
end

-- `list`: one of LISTS. Called every frame; `lift`, 0 to 1, winds it up through the last seconds.
-- `go`: how long until the fight starts, for a song to land on.
function Music.step(list: string, dt: number, lift: number?, go: number?)
	untilGo = go
	local p = playing
	if p and p.list ~= list then
		local first = LISTS[list][1]
		if first.id == p.track.id and not first.drop then
			-- (The same song in both places just goes on.)
			p.list, p.track = list, first
		else
			table.insert(fading, p)
			playing = nil
			p = nil
			-- (Each place begins with the first on its list.)
			if not ready[list] then
				at[list] = 0
			end
		end
	end
	-- (There's only silence left in it: on to the next.)
	if p and p.track.to and p.loaded and p.sound.TimePosition >= p.track.to then
		table.insert(fading, p)
		playing = nil
		p = nil
	end
	if p and not p.loaded and os.clock() > p.giveUp then
		bad[p.track.id] = os.clock() + AGAIN
		p.sound:Destroy()
		playing = nil
		p = nil
	end
	if not p then
		start(list)
		p = playing
	end
	depth = math.clamp(depth + (if Music.under then dt / 0.12 else -dt / 0.5), 0, 1)
	tone.Enabled = depth > 0
	tone.HighGain, tone.MidGain = -40 * depth, -14 * depth
	local want = if os.clock() < lowTo then deep else 0
	low = if low < want then math.min(want, low + dt * 6) else math.max(want, low - dt * 0.9)
	if p and p.held and (not go or go <= (p.track.drop or 0)) then
		p.held = false
		p.up = 1 -- (from its very beginning: nothing to fade in)
		p.checkAt = os.clock() + 0.7
		p.sound.TimePosition = math.max(0, (p.track.drop or 0) - (go or LEAD))
		p.sound:Resume()
	end
	if p then
		p.level += (p.track.volume - p.level) * math.min(1, dt * 2)
		-- (It comes up once it's really there, and not on top of the one that's going.)
		if p.loaded and not p.held and #fading == 0 then
			p.up = math.min(1, p.up + dt / IN)
		end
		-- (A player that took a moment to get going is put right while it's still coming up.)
		local drop = p.track.drop
		if go and drop and p.loaded and not p.held and p.checks > 0 and go > 2 and os.clock() >= p.checkAt then
			p.checks -= 1
			p.checkAt = os.clock() + 0.7
			if p.sound.TimeLength > drop and math.abs(p.sound.TimePosition - (drop - go)) > 0.09 then
				p.sound.TimePosition = drop - go
			end
		end
		p.sound.Volume = p.level * p.up * (1 - low)
		p.sound.PlaybackSpeed += (1 + 0.12 * (lift or 0) - p.sound.PlaybackSpeed) * math.min(1, dt * 3)
	end
	for i = #fading, 1, -1 do
		local f = fading[i]
		f.up -= dt / OUT
		if f.up <= 0 then
			f.sound:Destroy()
			table.remove(fading, i)
		else
			f.sound.Volume = f.level * f.up * (1 - low)
		end
	end
end

-- (For the tests.)
function Music.peek(): (Playing?, { [string]: { Track } })
	return playing, LISTS
end
function Music.refuse(id: number)
	bad[id] = math.huge
end

return Music
