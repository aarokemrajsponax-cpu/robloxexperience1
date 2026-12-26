--!strict
-- The music: one list for each place, faded from one to the other. All of it is on Roblox under
-- Roblox's own deals with the labels (Monstercat, DistroKid, APM), so it may be played in a game.
-- To change a song, change its id. Each was measured: `volume` brings them all to the same loudness.
--
-- A fight's songs are timed. `drop` is the second it all comes in, and the song is started just far
-- enough ahead that it lands on GO.

local ContentProvider = game:GetService("ContentProvider")
local SoundService = game:GetService("SoundService")

local Music = {}

type Track = { id: number, volume: number, from: number?, drop: number? } -- `from`: seconds in, where it starts
local LISTS: { [string]: { Track } } = {
	-- At home: sunny and easy.
	base = {
		{ id = 76848507102304, volume = 0.124 }, -- LiQWYD, Poolside
		{ id = 111531789034719, volume = 0.086, from = 12 }, -- Tobu, Life
		{ id = 135365894497804, volume = 0.095 }, -- Tobu, Sweet Story
		{ id = 5410081814, volume = 0.143 }, -- CloudNone, Spring Snow
		{ id = 79308033883880, volume = 0.088 }, -- Tobu, Smile
		{ id = 5410085863, volume = 0.126, from = 10 }, -- CloudNone, From Here
		{ id = 86617771734161, volume = 0.098, from = 9 }, -- Tobu, Sprinkles
	},
	-- Up in the arena, waiting for a round.
	wait = {
		{ id = 7023887630, volume = 0.105, from = 9 }, -- Hyper Potions & Nokae, Expedition
		{ id = 7023861220, volume = 0.12, from = 12 }, -- Half an Orange, Video Games
		{ id = 7028957903, volume = 0.092, from = 12 }, -- Stephen Walking, Glide
		{ id = 84351917540045, volume = 0.114, from = 12 }, -- Tobu, Natural High
	},
	-- The fight.
	arena = {
		{ id = 5410086218, volume = 0.151, drop = 44.45 }, -- Noisestorm, Crab Rave
		{ id = 99445078556609, volume = 0.184, drop = 52.57 }, -- Tobu, Hope
		{ id = 7024340270, volume = 0.14, drop = 28.59 }, -- Pegboard Nerds & Tokyo Machine, Moshi
		{ id = 84431822033869, volume = 0.16, drop = 67.02 }, -- Tobu, Candyland Pt. II
		{ id = 7024220835, volume = 0.18, drop = 74.61 }, -- Nitro Fun, Easter Egg
		{ id = 79451196298919, volume = 0.146, drop = 82.03 }, -- Tobu, Infectious
		{ id = 7028518546, volume = 0.168, drop = 34.67 }, -- Protostar, New Horizons
		{ id = 5410080475, volume = 0.182, drop = 42.5 }, -- Pixel Terror, Machina
	},
	-- The Monarch's Domain: waiting, her three phases (each from just before it breaks), and how it ends.
	garden = { { id = 120621905633326, volume = 0.266 } }, -- Zero-Project, Winter Princess
	waltz = { { id = 139488665764275, volume = 0.24, from = 13 } }, -- Zero-Project, Gothic
	storm = { { id = 7029031068, volume = 0.214, from = 51.6 } }, -- Varien, The Language of Angels
	fury = { { id = 121782963632079, volume = 0.182, from = 53.2 } }, -- Zero-Project, Darkness Falls
	dawn = { { id = 132575056090579, volume = 0.168, from = 50.6 } }, -- Tobu, Heroes
	dust = { { id = 1836980150, volume = 0.51 } }, -- Into Dust
}
-- (If a place's own song can't be had, one from Roblox's library that always can.)
local SPARE: { [string]: Track } = {
	base = { id = 1839744286, volume = 0.166 }, -- Tropical Summer
	wait = { id = 9038274387, volume = 0.16 }, -- Next Level
	arena = { id = 1846368080, volume = 0.268 }, -- Stadium Rave (A)
	garden = { id = 1837211641, volume = 0.33 }, -- The Enchanted Forest
	waltz = { id = 1835713365, volume = 0.315 }, -- Dark Waltz
	storm = { id = 137108836673204, volume = 0.38, from = 24 }, -- Dance of the Sugar Plum Fairy (Trailerized)
	fury = { id = 1841708244, volume = 0.286, from = 68 }, -- The Final Battle
	dawn = { id = 134473226821955, volume = 0.56 }, -- Victorious Journey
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

type Playing = { sound: Sound, list: string, track: Track, giveUp: number, up: number, loaded: boolean, checks: number, checkAt: number }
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
		at[list] = (at[list] or math.random(0, #tracks - 1)) % #tracks + 1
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
	local p: Playing = { sound = s, list = list, track = track, giveUp = os.clock() + WAIT, up = 0, loaded = false, checks = 3, checkAt = 0 }
	playing = p
	local function here()
		if p.loaded or playing ~= p then
			return
		end
		p.loaded = true
		local drop = track.drop
		if drop then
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
	if p then
		-- (It comes up once it's really there, and not on top of the one that's going.)
		if p.loaded and #fading == 0 then
			p.up = math.min(1, p.up + dt / IN)
		end
		-- (A player that took a moment to get going is put right while it's still coming up.)
		local drop = p.track.drop
		if go and drop and p.loaded and p.checks > 0 and go > 2 and os.clock() >= p.checkAt then
			p.checks -= 1
			p.checkAt = os.clock() + 0.7
			if p.sound.TimeLength > drop and math.abs(p.sound.TimePosition - (drop - go)) > 0.09 then
				p.sound.TimePosition = drop - go
			end
		end
		p.sound.Volume = p.track.volume * p.up * (1 - low)
		p.sound.PlaybackSpeed += (1 + 0.12 * (lift or 0) - p.sound.PlaybackSpeed) * math.min(1, dt * 3)
	end
	for i = #fading, 1, -1 do
		local f = fading[i]
		f.up -= dt / OUT
		if f.up <= 0 then
			f.sound:Destroy()
			table.remove(fading, i)
		else
			f.sound.Volume = f.track.volume * f.up * (1 - low)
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
