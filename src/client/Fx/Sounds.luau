--!strict
-- Plays the sounds in Shared/SoundBook: flat, or from a place in the world. Each name keeps a few
-- players of its own, so the same sound can overlap without piling up.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")
local SoundBook = require(ReplicatedStorage.Shared.SoundBook)

local Sounds = {}

local MOST = 4 -- of one sound at once
local group = Instance.new("SoundGroup")
group.Name = "Effects"
group.Volume = 1
group.Parent = SoundService
Sounds.group = group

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

export type How = { at: Vector3?, pitch: number?, volume: number? }

function Sounds.play(name: string, how: How?)
	local book = SoundBook[name]
	if not book then
		return
	end
	local h: How = how or {}
	turn[name] = (turn[name] or 0) % #book.takes + 1
	local take = book.takes[turn[name]]
	local key = name .. (if h.at then "@" else "") .. turn[name]
	local pool = pools[key]
	if not pool then
		pool = { sounds = {}, next = 0 }
		pools[key] = pool
	end
	pool.next = pool.next % MOST + 1
	local old = pool.sounds[pool.next]
	local s: Sound = if old and old.Parent then old else Instance.new("Sound")
	if s ~= old then
		s.Name = name
		s.SoundId = "rbxassetid://" .. take.id
		s.SoundGroup = group
		-- (Only the part that matters: many recordings start with silence.)
		s.PlaybackRegionsEnabled = true
		s.PlaybackRegion = NumberRange.new(take.from, take.to)
		s.RollOffMode = Enum.RollOffMode.InverseTapered
		s.RollOffMinDistance = 16
		s.RollOffMaxDistance = 110
		s.Parent = if h.at then place(h.at) else SoundService
		pool.sounds[pool.next] = s
	elseif h.at then
		local p = s.Parent
		if p and p:IsA("BasePart") then
			p.CFrame = CFrame.new(h.at)
		end
	end
	s.Volume = take.volume * (h.volume or 1)
	s.PlaybackSpeed = book.pitch * (h.pitch or 1) * (1 + (random:NextNumber() - 0.5) * book.spread * 2)
	s:Play()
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
