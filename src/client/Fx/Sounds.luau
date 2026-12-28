--!strict
-- Plays the sounds in Shared/SoundBook: flat, or from a place in the world. Each name keeps a few
-- players of its own, so the same sound can overlap without piling up. The big ones turn the music
-- down for a moment, and only one jingle plays at a time.

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local SoundBook = require(ReplicatedStorage.Shared.SoundBook)
local Music = require(script.Parent.Music)

local Sounds = {}

local MOST = 4 -- of one sound at once
local group = Instance.new("SoundGroup")
group.Name = "Effects"
group.Volume = 1
group.Parent = SoundService
Sounds.group = group
-- (Many hits at once are pressed together rather than crackling.)
local press = Instance.new("CompressorSoundEffect")
press.Threshold, press.Ratio, press.Attack, press.Release, press.GainMakeup = -10, 5, 0.004, 0.12, 0
press.Parent = group

local pools: { [string]: { sounds: { Sound }, next: number } } = {}
local turn: { [string]: number } = {}
local random = Random.new()

local stage: Folder? = nil
local function place(at: Vector3): BasePart
	local s = stage or Instance.new("Folder")
	if not stage then
		s.Name = "Sounds"
		s.Parent = Workspace
		stage = s
	end
	local p = Instance.new("Part")
	p.Name = "At"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.CFrame = CFrame.new(at)
	p.Parent = s
	return p
end

local function make(name: string, take: SoundBook.Take, parent: Instance): Sound
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundId = "rbxassetid://" .. take.id
	s.SoundGroup = group
	-- (Only the part that matters: many recordings start with silence.)
	s.PlaybackRegionsEnabled = true
	s.PlaybackRegion = NumberRange.new(take.from, take.to)
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 16
	s.RollOffMaxDistance = 110
	s.Parent = parent
	return s
end

local NONE: { SoundBook.Take } = {}
local function extra(book: SoundBook.Sound): { SoundBook.Take }
	return book.with or NONE
end

local gone: { [string]: boolean } = {} -- those Roblox won't hand over
-- Every sound, fetched ahead of time: the first swing of a bat should be heard as it's swung, not
-- when it has finished loading.
function Sounds.prepare()
	local all: { Instance } = {}
	for name, book in SoundBook do
		for k, take in book.takes do
			local s = make(name, take, SoundService)
			pools[name .. k] = { sounds = { s }, next = 0 }
			if not book.instead then
				table.insert(all, s)
			end
		end
		for k, take in extra(book) do
			local s = make(name .. "+" .. k, take, SoundService)
			pools[name .. "+" .. k] = { sounds = { s }, next = 0 }
			table.insert(all, s)
		end
	end
	-- (One with a stand-in is fetched by itself, to hear at once if it can't be had.)
	for name, book in SoundBook do
		if book.instead then
			local s = pools[name .. "1"].sounds[1]
			task.spawn(function()
				pcall(function()
					ContentProvider:PreloadAsync({ s }, function(_id, status)
						if status == Enum.AssetFetchStatus.Failure then
							gone[name] = true
							warn(string.format("Roblox won't play the sound '%s' (%s): '%s' is heard in its place.", name, s.SoundId, book.instead :: string))
						end
					end)
				end)
			end)
		end
	end
	task.spawn(function()
		pcall(function()
			ContentProvider:PreloadAsync(all)
		end)
	end)
end

export type How = { at: Vector3?, pitch: number?, volume: number? }

Sounds.count = 0 -- how many have been played
local SAME = 0.05 -- the same one twice within this is one sound
local lately: { [string]: number } = {}
local CROWD = 3 -- of one sound in different places at once: a volley is a few near ones, not twenty
local crowds: { [string]: { at: number, list: { { part: BasePart, far: number } } } } = {}
local jingleTo = -math.huge

-- One more of these at the same moment? True if it's taken care of: too many already, so the farthest
-- of them gives up its place, or this one isn't heard.
local function crowded(name: string, at: Vector3, clock: number): (boolean, number)
	local camera = Workspace.CurrentCamera
	local far = if camera then (camera.CFrame.Position - at).Magnitude else 0
	local crowd = crowds[name]
	if not crowd or clock - crowd.at >= SAME then
		crowds[name] = { at = clock, list = {} }
		return false, far
	end
	if #crowd.list < CROWD then
		return false, far
	end
	local worst = crowd.list[1]
	for _, one in crowd.list do
		if one.far > worst.far then
			worst = one
		end
	end
	if far < worst.far then
		worst.far = far
		worst.part.CFrame = CFrame.new(at)
	end
	return true, far
end

-- One recording, from its own few players.
local function sound(key: string, name: string, take: SoundBook.Take, at: Vector3?): Sound
	local pool = pools[key]
	if not pool then
		pool = { sounds = {}, next = 0 }
		pools[key] = pool
	end
	pool.next = pool.next % MOST + 1
	local old = pool.sounds[pool.next]
	local s: Sound = if old and old.Parent then old else make(name, take, if at then place(at) else SoundService)
	pool.sounds[pool.next] = s
	local p = s.Parent
	if at and p and p:IsA("BasePart") then
		p.CFrame = CFrame.new(at)
	end
	return s
end

-- One that goes on and on, for whoever wants it to turn up and down and to put away. (Client/Phone: a purr.)
function Sounds.loop(name: string, parent: Instance): Sound
	local take = SoundBook[name].takes[1]
	local s = make(name, take, parent)
	s.LoopRegion = NumberRange.new(take.from, take.to)
	s.Looped = true
	s.Volume = 0
	return s
end

-- Cut short: something that was leading up to what has now happened.
function Sounds.stop(name: string)
	for k = 1, #SoundBook[name].takes do
		local pool = pools[name .. k]
		if pool then
			for _, s in pool.sounds do
				s:Stop()
			end
		end
	end
end

local NOTE = 2 ^ (1 / 12)
local UP = { 0, 2, 4, 7, 9, 12 } -- how a run climbs, in notes: a scale with no wrong ones in it
local runs: { [string]: { at: number, up: number } } = {}

local tails: { [Sound]: Tween } = {} -- those dying away

function Sounds.play(name: string, how: How?)
	local book = SoundBook[name]
	if not book then
		return
	end
	if book.instead and gone[name] then
		Sounds.play(book.instead, how)
		return
	end
	local h: How = how or {}
	local clock = os.clock()
	local far = 0
	if h.at then
		local many
		many, far = crowded(name, h.at, clock)
		if many then
			return
		end
	else
		if clock - (lately[name] or -math.huge) < SAME then
			return
		end
		lately[name] = clock
	end
	-- (A jingle over the end of another is just noise: the second makes do with a chime.)
	if book.jingle then
		if clock < jingleTo then
			Sounds.play("notice", h)
			return
		end
		jingleTo = clock + (book.takes[1].to - book.takes[1].from) / book.pitch * 0.8
	end
	Sounds.count += 1
	turn[name] = (turn[name] or 0) % #book.takes + 1
	local take = book.takes[turn[name]]
	local s = sound(name .. (if h.at then "@" else "") .. turn[name], name, take, h.at)
	local pitch = (h.pitch or 1) * (1 + (random:NextNumber() - 0.5) * book.spread * 2)
	if book.climb and not h.at then
		local run = runs[name]
		local up = if run and clock - run.at < book.climb then math.min(run.up + 1, #UP) else 1
		runs[name] = { at = clock, up = up }
		pitch *= NOTE ^ (UP[up] * 0.6)
	end
	s.Volume = take.volume * (h.volume or 1)
	s.PlaybackSpeed = book.pitch * pitch
	s:Play()
	local fade = take.fade
	if fade then
		-- (Setting the volume again, the next time it's played, is what a tween still going would undo.)
		local old = tails[s]
		if old then
			old:Cancel()
			s.Volume = take.volume * (h.volume or 1)
		end
		local long = (take.to - take.from) / s.PlaybackSpeed
		local tail = TweenService:Create(s, TweenInfo.new(fade, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, math.max(0, long - fade)), { Volume = 0 })
		tails[s] = tail
		tail:Play()
	end
	-- (What goes with it. From far off, the thing itself is enough.)
	if far < 70 then
		for k, also in extra(book) do
			local more = sound(name .. (if h.at then "@+" else "+") .. k, name .. "+" .. k, also, h.at)
			more.Volume = also.volume * (h.volume or 1)
			more.PlaybackSpeed = (also.pitch or 1) * pitch
			more:Play()
		end
	end
	local spot = s.Parent
	if h.at and spot and spot:IsA("BasePart") then
		table.insert(crowds[name].list, { part = spot, far = far })
	end
	if book.duck and not h.at then
		Music.duck(book.duck, (take.to - take.from) / s.PlaybackSpeed)
	end
end

-- The air of Vespera's garden: falling water and crickets, going round and round under everything
-- else. `much` is how loud, 0 to 1; it gets there gently, and stops altogether at nothing.
local BED = { { id = 9120557693, volume = 0.34 }, { id = 9112764573, volume = 1.5 } }
local bed: { Sound } = {}
local air = 0
function Sounds.air(much: number, dt: number)
	if air == much then
		return
	end
	air = if air < much then math.min(much, air + dt * 0.5) else math.max(much, air - dt * 0.8)
	for k, b in BED do
		if not bed[k] then
			local new = Instance.new("Sound")
			new.Name = "Air"
			new.SoundId = "rbxassetid://" .. b.id
			new.SoundGroup = group
			new.Looped = true
			new.Volume = 0
			new.Parent = SoundService
			new:Play()
			bed[k] = new
		end
		bed[k].Volume = b.volume * air
	end
	if air == 0 then
		for _, s in bed do
			s:Destroy()
		end
		table.clear(bed)
	end
end

return Sounds
