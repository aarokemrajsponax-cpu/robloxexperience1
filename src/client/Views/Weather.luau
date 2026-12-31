--!strict
-- What drifts through the air in a season: snow, petals, leaves, sparks. It goes where the camera
-- goes, on this screen only, and stops under a roof. Small things that only glow are particles;
-- petals and leaves are a few thin parts, turning as they fall.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Plot = require(ReplicatedStorage.Shared.Plot)
local Seasons = require(ReplicatedStorage.Shared.Seasons)

local Weather = {}
Weather.calm = false

-- Particles: how many a second, how long each lasts, which way it's sent (from above or below), how
-- it's pulled, how big, how much it glows, how long and thin.
export type Air = { rate: number, life: number, fall: number, drift: number, size: number, glow: number, below: boolean?, thin: number?, white: boolean? }
local AIR: { [string]: Air } = {
	snow = { rate = 60, life = 6, fall = 5, drift = 1.4, size = 0.34, glow = 0.35, white = true },
	rain = { rate = 90, life = 0.9, fall = 46, drift = 0, size = 0.5, glow = 0.2, thin = 2.6, white = true },
	sparks = { rate = 14, life = 5, fall = 2.4, drift = 1.6, size = 0.42, glow = 1 },
	stars = { rate = 7, life = 1.6, fall = 26, drift = 9, size = 0.8, glow = 1, thin = 1.4 },
	bubbles = { rate = 12, life = 6, fall = 2.6, drift = 0.8, size = 0.5, glow = 0.5, below = true },
	spirits = { rate = 9, life = 6, fall = 2, drift = 1.2, size = 0.7, glow = 1, below = true },
	-- (Only in the owner's shows.)
	downpour = { rate = 220, life = 0.8, fall = 62, drift = 8, size = 0.55, glow = 0.25, thin = 3, white = true },
	blizzard = { rate = 190, life = 3, fall = 13, drift = 15, size = 0.44, glow = 0.4, white = true },
	gold = { rate = 34, life = 4, fall = 5, drift = 1.2, size = 0.6, glow = 1 },
	cinders = { rate = 40, life = 4, fall = 4, drift = 3, size = 0.5, glow = 1, below = true },
	embers = { rate = 14, life = 5, fall = 2.4, drift = 1.2, size = 0.36, glow = 1, below = true },
}
Weather.AIR = AIR
local MANY = 22 -- petals or leaves
local BOX = Vector3.new(76, 34, 76) -- the room of air round the camera they're kept in
local HIGH = 20

local FAR = 5 -- times as big, when it's a long way off
local on, off = "", false -- the season drawn, and whether it's that
local folder: Folder? = nil
local cloud: Part? = nil
local emitter: ParticleEmitter? = nil
local rate = 0
type Piece = { part: BasePart, at: Vector3, fall: number, seed: number }
local pieces: { Piece } = {}
local cover, coverAt = false, 0

function Weather.clear()
	if folder then
		folder:Destroy()
	end
	folder, cloud, emitter = nil, nil, nil
	table.clear(pieces)
	on = ""
end

local function build(season: Seasons.Season, far: boolean)
	Weather.clear()
	on, off = season.id, far
	local k = if far then FAR else 1
	local f = Instance.new("Folder")
	f.Name = "Weather"
	f.Parent = Workspace.CurrentCamera or Workspace
	folder = f
	local air = AIR[season.air]
	if air then
		local p = Kit.block(f, "Sky", if far then Vector3.new(190, 1, 60) else Vector3.new(80, 1, 80), CFrame.new(), Palette.White, { fade = 1, shadow = false })
		local e = Instance.new("ParticleEmitter")
		e.Name = "Air"
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(if air.white then Palette.White else season.glow, if air.white then Color3.fromRGB(214, 232, 250) else season.glow:Lerp(season.colour, 0.4))
		e.LightEmission = air.glow
		e.LightInfluence = if air.white then 0.3 else 0
		e.EmissionDirection = if air.below then Enum.NormalId.Top else Enum.NormalId.Bottom
		e.Speed = NumberRange.new(air.fall * 0.8 * k, air.fall * 1.2 * k)
		e.Lifetime = NumberRange.new(air.life * 0.8, air.life * 1.1)
		e.Acceleration = Vector3.new(air.drift, 0, air.drift * 0.4)
		e.SpreadAngle = Vector2.new(if air.thin then 0 else 14, if air.thin then 0 else 14)
		e.Rotation = if air.thin then NumberRange.new(0) else NumberRange.new(0, 360)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.12, air.size * k), NumberSequenceKeypoint.new(0.8, air.size * k), NumberSequenceKeypoint.new(1, 0) })
		if air.thin then
			e.Squash = NumberSequence.new(air.thin)
			e.Orientation = Enum.ParticleOrientation.FacingCameraWorldUp
		end
		e.Rate = 0
		e.Parent = p
		cloud, emitter, rate = p, e, air.rate
		return
	end
	local random = Random.new(9)
	for n = 1, MANY do
		local colour = season.wraps[n % #season.wraps + 1]:Lerp(season.glow, random:NextNumber(0, 0.6))
		local p = Kit.egg(f, "Leaf", if season.air == "petals" then Vector3.new(0.42, 0.07, 0.62) else Vector3.new(0.46, 0.06, 0.84), CFrame.new(0, -440, 0), colour, { shadow = false })
		table.insert(pieces, {
			part = p :: BasePart,
			at = Vector3.new(random:NextNumber(0, BOX.X), random:NextNumber(0, BOX.Y), random:NextNumber(0, BOX.Z)),
			fall = random:NextNumber(2.2, 4),
			seed = random:NextNumber(0, 10),
		})
	end
end

-- `season`: the one that's on, or nil for clear air. `much`: how much of it there is (1 if it's left out). `far`:
-- it's not round them but a long way off, coming from there: a curtain of it. (Not leaves: they'd be too small to
-- see.)
function Weather.step(now: number, eye: Vector3, season: Seasons.Season?, much: number?, far: CFrame?)
	if not season then
		if on ~= "" then
			Weather.clear()
		end
		return
	end
	if season.id ~= on or (far ~= nil) ~= off then
		build(season, far ~= nil)
	end
	if now >= coverAt then
		coverAt = now + 0.3
		cover = Plot.indoors(eye)
	end
	if cloud and emitter then
		local air = AIR[season.air]
		cloud.CFrame = far or CFrame.new(eye + Vector3.new(0, if air.below then -9 else HIGH, 0))
		emitter.Rate = if cover then 0 else rate * (much or 1) * (if Weather.calm then 0.3 else 1)
	end
	for n, p in pieces do
		if cover or far or (Weather.calm and n % 3 ~= 0) then
			p.part.CFrame = CFrame.new(0, -440, 0)
		else
			-- (Each falls for ever through the same air, and is seen wherever it is near the camera.)
			local x = p.at.X + now * 1.6 + math.sin(now * 0.8 + p.seed) * 1.6
			local y = p.at.Y - now * p.fall
			local z = p.at.Z + now * 0.7 + math.cos(now * 0.7 + p.seed) * 1.4
			local from = eye - BOX / 2
			p.part.CFrame = CFrame.new(from.X + (x - from.X) % BOX.X, from.Y + (y - from.Y) % BOX.Y, from.Z + (z - from.Z) % BOX.Z) * CFrame.Angles(now * 1.3 + p.seed, p.seed, math.sin(now + p.seed) * 0.8)
		end
	end
end

return Weather
