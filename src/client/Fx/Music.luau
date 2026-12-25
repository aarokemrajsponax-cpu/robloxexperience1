--!strict
-- The music: one list for the arena, one for home, and one for each part of Vespera's battle, faded
-- from one to the other. Licensed tracks from Roblox's own library (APM). To use your own, change
-- the ids.

local SoundService = game:GetService("SoundService")

local Music = {}

type Track = { id: number, volume: number, from: number? } -- `from`: seconds in, where it starts
local LISTS: { [string]: { Track } } = {
	arena = {
		{ id = 1837088784, volume = 0.72 }, -- Digital Dawn
		{ id = 1846368080, volume = 0.79 }, -- Stadium Rave (A)
		{ id = 1842046618, volume = 0.78 }, -- After Party (b)
		{ id = 1842062821, volume = 0.54 }, -- Lets Go (a)
		{ id = 9038274387, volume = 0.6 }, -- Next Level
	},
	base = {
		{ id = 1839744286, volume = 0.64 }, -- Tropical Summer
		{ id = 1836105293, volume = 0.46 }, -- Tender Tropical House
		{ id = 1836042433, volume = 0.47 }, -- Beach Rave
	},
	-- The Monarch's Domain: waiting, her three phases, and how it ends.
	garden = { { id = 1837211641, volume = 1.1 } }, -- The Enchanted Forest
	waltz = { { id = 1835713365, volume = 0.83 } }, -- Dark Waltz
	storm = { { id = 137108836673204, volume = 0.95, from = 24 } }, -- Dance of the Sugar Plum Fairy (Trailerized)
	fury = { { id = 1841708244, volume = 0.68, from = 68 } }, -- The Final Battle
	dawn = { { id = 134473226821955, volume = 1.4 } }, -- Victorious Journey
	dust = { { id = 1836980150, volume = 1.5 } }, -- Into Dust
}
local LEVEL: { [string]: number } = { arena = 0.34, base = 0.26, garden = 0.3, waltz = 0.38, storm = 0.4, fury = 0.42, dawn = 0.4, dust = 0.34 }

local group = Instance.new("SoundGroup")
group.Name = "Music"
group.Volume = 1
group.Parent = SoundService
Music.group = group

local playing: { sound: Sound, list: string, full: number, giveUp: number }? = nil
local WAIT = 20 -- a track that still hasn't loaded after this long is passed over
local fading: { Sound } = {}
local at: { [string]: number } = {}

local function start(list: string)
	local tracks = LISTS[list]
	at[list] = (at[list] or math.random(0, #tracks - 1)) % #tracks + 1
	local track = tracks[at[list]]
	local s = Instance.new("Sound")
	s.Name = "Music"
	s.SoundGroup = group
	s.Volume = 0
	s.Parent = SoundService
	playing = { sound = s, list = list, full = track.volume * LEVEL[list], giveUp = os.clock() + WAIT }
	s.Loaded:Connect(function()
		local p = playing
		if p and p.sound == s then
			p.giveUp = math.huge
			if track.from then
				s.TimePosition = track.from
			end
		end
	end)
	s.Ended:Connect(function()
		local p = playing
		if p and p.sound == s then
			playing = nil
			s:Destroy()
		end
	end)
	s.SoundId = "rbxassetid://" .. track.id
	s:Play()
end

-- `list`: one of LISTS. Called every frame; `lift` speeds the last ten seconds up a touch.
function Music.step(list: string, dt: number, lift: boolean?)
	local p = playing
	if p and p.list ~= list then
		table.insert(fading, p.sound)
		playing = nil
		p = nil
	end
	if p and os.clock() > p.giveUp then
		p.sound:Destroy()
		playing = nil
		p = nil
	end
	if not p then
		start(list)
		p = playing
	end
	if p then
		p.sound.Volume = math.min(p.full, p.sound.Volume + dt * p.full / 1.2)
		p.sound.PlaybackSpeed += ((if lift then 1.08 else 1) - p.sound.PlaybackSpeed) * math.min(1, dt * 3)
	end
	for i = #fading, 1, -1 do
		local s = fading[i]
		s.Volume -= dt * 0.35
		if s.Volume <= 0 then
			s:Destroy()
			table.remove(fading, i)
		end
	end
end

return Music
