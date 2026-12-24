--!strict
-- A few sounds that come with Roblox itself, until there's a theme to choose real ones for.

local SoundService = game:GetService("SoundService")

local Sounds = {}

type Spec = { file: string, volume: number, speed: number }
local FILES: { [string]: Spec } = {
	swing = { file = "swordlunge.wav", volume = 0.18, speed = 1.3 },
	hurt = { file = "swordslash.wav", volume = 0.35, speed = 0.8 },
	grab = { file = "electronicpingshort.wav", volume = 0.4, speed = 1 },
	loose = { file = "snap.mp3", volume = 0.5, speed = 0.9 },
	settle = { file = "electronicpingshort.wav", volume = 0.2, speed = 0.7 },
	tick = { file = "clickfast.wav", volume = 0.5, speed = 1 },
	win = { file = "electronicpingshort.wav", volume = 0.6, speed = 1.5 },
}

local made: { [string]: Sound } = {}

function Sounds.play(name: string)
	local spec = FILES[name]
	if not spec then
		return
	end
	local known = made[name]
	if known then
		known:Play()
		return
	end
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundId = "rbxasset://sounds/" .. spec.file
	s.Volume = spec.volume
	s.PlaybackSpeed = spec.speed
	s.Parent = SoundService
	made[name] = s
	s:Play()
end

return Sounds
