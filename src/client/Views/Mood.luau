--!strict
-- The light everything is seen in, when it isn't the island's afternoon: the night over the Domain,
-- which changes as the battle does, the dusk by the gate when it stands open, and each arena's hour of
-- the day. The island's own
-- light (server/World/Sky) is remembered the first time, and always put back exactly.

local Lighting = game:GetService("Lighting")

local Mood = {}

local rgb = Color3.fromRGB
export type Light = {
	time: number, -- o'clock
	bright: number,
	ambient: Color3,
	outdoor: Color3,
	top: Color3,
	exposure: number,
	air: number, -- how thick
	haze: number,
	airColour: Color3,
	airFade: Color3,
	tint: Color3,
	contrast: number,
	bloom: number,
}

Mood.LIGHTS = {
	-- Waiting, and her coming in: a clear violet night.
	Night = { time = 0.6, bright = 1.7, ambient = rgb(98, 86, 150), outdoor = rgb(112, 98, 170), top = rgb(196, 184, 255), exposure = 0.16, air = 0.27, haze = 1.3, airColour = rgb(120, 98, 196), airFade = rgb(66, 50, 128), tint = rgb(250, 246, 255), contrast = 0.1, bloom = 0.42 },
	-- Her challenge: cold, and teal.
	Storm = { time = 0.6, bright = 1.8, ambient = rgb(76, 100, 148), outdoor = rgb(86, 116, 166), top = rgb(170, 230, 255), exposure = 0.14, air = 0.32, haze = 1.7, airColour = rgb(74, 130, 190), airFade = rgb(36, 58, 122), tint = rgb(240, 250, 255), contrast = 0.12, bloom = 0.46 },
	-- The last of it: dark, and rose.
	Fury = { time = 0.6, bright = 1.9, ambient = rgb(112, 70, 134), outdoor = rgb(128, 78, 150), top = rgb(255, 180, 230), exposure = 0.12, air = 0.36, haze = 2.1, airColour = rgb(150, 66, 158), airFade = rgb(70, 24, 92), tint = rgb(255, 242, 250), contrast = 0.15, bloom = 0.52 },
	-- Her last stand: hardly any light but the flowers'.
	Eclipse = { time = 0.6, bright = 1.1, ambient = rgb(66, 48, 92), outdoor = rgb(72, 50, 100), top = rgb(230, 150, 210), exposure = 0.06, air = 0.42, haze = 2.4, airColour = rgb(92, 38, 104), airFade = rgb(34, 12, 50), tint = rgb(255, 238, 248), contrast = 0.17, bloom = 0.6 },
	-- Morning, for whoever sent her home.
	Dawn = { time = 6.35, bright = 2.3, ambient = rgb(144, 124, 142), outdoor = rgb(166, 140, 152), top = rgb(255, 226, 190), exposure = 0.16, air = 0.28, haze = 1.6, airColour = rgb(244, 190, 178), airFade = rgb(176, 120, 170), tint = rgb(255, 250, 244), contrast = 0.09, bloom = 0.4 },
	-- By the open gate, on the island.
	Gate = { time = 17.75, bright = 2.0, ambient = rgb(108, 98, 140), outdoor = rgb(124, 112, 156), top = rgb(230, 200, 250), exposure = 0.1, air = 0.27, haze = 1.4, airColour = rgb(178, 150, 220), airFade = rgb(150, 116, 190), tint = rgb(252, 248, 255), contrast = 0.09, bloom = 0.36 },
	-- The arenas: the Garden late in the afternoon, the Observatory under the stars (lit well enough
	-- that nobody has to look for a cocoon in the dark), and the Oasis with the sun going down.
	Garden = { time = 15.6, bright = 2.7, ambient = rgb(120, 118, 128), outdoor = rgb(142, 138, 146), top = rgb(255, 236, 204), exposure = 0.12, air = 0.24, haze = 1.1, airColour = rgb(214, 218, 238), airFade = rgb(240, 226, 216), tint = rgb(255, 252, 246), contrast = 0.09, bloom = 0.3 },
	Observatory = { time = 0.4, bright = 2.1, ambient = rgb(122, 124, 176), outdoor = rgb(134, 138, 194), top = rgb(206, 214, 255), exposure = 0.24, air = 0.22, haze = 0.9, airColour = rgb(112, 120, 190), airFade = rgb(70, 74, 140), tint = rgb(250, 250, 255), contrast = 0.1, bloom = 0.42 },
	Oasis = { time = 16.9, bright = 2.5, ambient = rgb(134, 112, 122), outdoor = rgb(156, 128, 130), top = rgb(255, 218, 172), exposure = 0.1, air = 0.25, haze = 1.4, airColour = rgb(250, 206, 172), airFade = rgb(232, 152, 138), tint = rgb(255, 249, 240), contrast = 0.1, bloom = 0.32 },
	-- The owner's shows (Views/ShowView). Dark enough for what falls to be the brightest thing there is, and
	-- never so dark that anybody loses their way.
	Thunder = { time = 18.3, bright = 1.35, ambient = rgb(78, 84, 122), outdoor = rgb(88, 96, 140), top = rgb(176, 190, 255), exposure = 0.02, air = 0.36, haze = 2.2, airColour = rgb(84, 94, 142), airFade = rgb(44, 48, 86), tint = rgb(240, 244, 255), contrast = 0.15, bloom = 0.5 },
	Blizzard = { time = 7.2, bright = 1.9, ambient = rgb(122, 150, 186), outdoor = rgb(138, 170, 206), top = rgb(206, 236, 255), exposure = 0.06, air = 0.42, haze = 2.4, airColour = rgb(170, 208, 238), airFade = rgb(116, 164, 216), tint = rgb(236, 247, 255), contrast = 0.08, bloom = 0.4 },
	Meteors = { time = 18.1, bright = 1.7, ambient = rgb(126, 78, 82), outdoor = rgb(146, 88, 86), top = rgb(255, 168, 112), exposure = 0.03, air = 0.36, haze = 2.4, airColour = rgb(206, 92, 62), airFade = rgb(104, 30, 40), tint = rgb(255, 240, 230), contrast = 0.15, bloom = 0.5 },
	Galaxy = { time = 0.3, bright = 1.8, ambient = rgb(104, 88, 166), outdoor = rgb(116, 98, 184), top = rgb(212, 186, 255), exposure = 0.14, air = 0.22, haze = 0.8, airColour = rgb(96, 70, 176), airFade = rgb(48, 32, 112), tint = rgb(248, 242, 255), contrast = 0.13, bloom = 0.55 },
	Gold = { time = 16.7, bright = 2.7, ambient = rgb(146, 122, 92), outdoor = rgb(168, 138, 98), top = rgb(255, 222, 150), exposure = 0.1, air = 0.28, haze = 1.7, airColour = rgb(255, 214, 132), airFade = rgb(246, 170, 84), tint = rgb(255, 248, 228), contrast = 0.1, bloom = 0.42 },
	Chaos = { time = 0.5, bright = 1.6, ambient = rgb(124, 68, 104), outdoor = rgb(142, 74, 112), top = rgb(255, 150, 170), exposure = 0.05, air = 0.34, haze = 2, airColour = rgb(156, 44, 84), airFade = rgb(66, 16, 60), tint = rgb(255, 238, 242), contrast = 0.17, bloom = 0.55 },
} :: { [string]: Light }

local held = false -- an arena's light is up: the gate's keeps out of its way
local over = false -- one of the owner's shows is on: so does it then
local own: Light? = nil -- the island's
local now_: Light? = nil -- as it is; nil when it's the island's
local flash = 0

-- (The game's own: a round's last seconds put one of their own over the top.)
local function find(class: string): any
	for _, e in Lighting:GetChildren() do
		if e.ClassName == class and e.Name ~= "FinalLight" then
			return e
		end
	end
	return nil
end
local function read(): Light
	local L: any = Lighting
	local air, colour, bloom = find("Atmosphere"), find("ColorCorrectionEffect"), find("BloomEffect")
	return {
		time = L.ClockTime,
		bright = L.Brightness,
		ambient = L.Ambient,
		outdoor = L.OutdoorAmbient,
		top = L.ColorShift_Top,
		exposure = L.ExposureCompensation,
		air = if air then air.Density else 0.24,
		haze = if air then air.Haze else 0.9,
		airColour = if air then air.Color else rgb(200, 220, 244),
		airFade = if air then air.Decay else rgb(232, 236, 244),
		tint = if colour then colour.TintColor else rgb(255, 255, 255),
		contrast = if colour then colour.Contrast else 0.08,
		bloom = if bloom then bloom.Intensity else 0.25,
	}
end
local function write(m: Light, extra: number)
	local L: any = Lighting
	L.ClockTime = m.time
	L.Brightness = m.bright
	L.Ambient = m.ambient
	L.OutdoorAmbient = m.outdoor
	L.ColorShift_Top = m.top
	L.ExposureCompensation = m.exposure + extra
	local air, colour, bloom = find("Atmosphere"), find("ColorCorrectionEffect"), find("BloomEffect")
	if air then
		air.Density, air.Haze, air.Color, air.Decay = m.air, m.haze, m.airColour, m.airFade
	end
	if colour then
		colour.TintColor, colour.Contrast = m.tint, m.contrast
	end
	if bloom then
		bloom.Intensity = m.bloom
	end
end
local function mix(a: Light, b: Light, t: number): Light
	local out: any = {}
	for name, value in a :: any do
		local to = (b :: any)[name]
		out[name] = if type(value) == "number" then value + (to - value) * t else value:Lerp(to, t)
	end
	-- (Round the clock the short way: never through noon.)
	local gap = ((b.time - a.time + 12) % 24) - 12
	out.time = (a.time + gap * t) % 24
	return out
end

-- One of the owner's shows in a place with a light of its own: so much of the show's (0 to 1), and everybody in it as
-- easy to see as they were.
function Mood.under(mine: Light, show: Light, much: number): Light
	local m = mix(mine, show, much)
	m.time = if much > 0.5 then show.time else mine.time
	m.bright = math.max(m.bright, mine.bright * 0.8)
	m.ambient, m.outdoor = m.ambient:Lerp(mine.ambient, 0.45), m.outdoor:Lerp(mine.outdoor, 0.45)
	m.exposure = math.max(m.exposure, mine.exposure - 0.03)
	m.air, m.haze = math.min(m.air, math.max(0.3, mine.air)), math.min(m.haze, math.max(1.7, mine.haze))
	m.contrast, m.bloom = math.min(m.contrast, 0.13), math.min(m.bloom, math.max(0.42, mine.bloom))
	return m
end
local guest: string?, share = nil, 0
-- The show's light that's over wherever they are now, and how much of it; nil when there isn't one.
function Mood.guest(name: string?, much: number)
	guest, share = name, much
end

-- Towards a light, over about `seconds`; nil for at once.
function Mood.to(name: string, dt: number, seconds: number?)
	local want = Mood.LIGHTS[name]
	if guest and not over then
		want = Mood.under(want, Mood.LIGHTS[guest], share)
	end
	if not own then
		own = read()
	end
	local from = now_ or (own :: Light)
	now_ = if seconds then mix(from, want, 1 - math.exp(-dt * 3 / seconds)) else want
	flash = math.max(0, flash - dt * 2.4)
	write(now_ :: Light, flash)
end

-- The island's light, with `much` (0 to 1) of another in it.
function Mood.blend(name: string, much: number)
	if held or over then
		return
	end
	if much <= 0.004 then
		if now_ then
			Mood.back()
		end
		return
	end
	local mine = own or read()
	own = mine
	now_ = mix(mine, Mood.LIGHTS[name], much)
	write(now_ :: Light, 0)
end

-- A show's light over the island, for as long as it's on; nil once it isn't, and the island's own comes back.
function Mood.show(name: string?, dt: number)
	if name then
		over = true
		Mood.to(name, dt, 1.5)
	elseif over then
		local mine, from = own, now_
		if mine and from and math.abs(from.bright - mine.bright) + math.abs(from.air - mine.air) * 4 > 0.03 then
			now_ = mix(from, mine, 1 - math.exp(-dt * 1.6))
			flash = math.max(0, flash - dt * 2.4)
			write(now_ :: Light, flash)
		else
			over = false
			Mood.back()
		end
	end
end
-- They've gone somewhere that has its own.
function Mood.leave()
	over = false
end

-- An arena's light for as long as this player is up there; nil when they aren't.
function Mood.arena(name: string?, dt: number)
	if name and Mood.LIGHTS[name] then
		Mood.to(name, dt, if held then 1.2 else nil)
		held = true
	elseif held then
		held = false
		Mood.back()
	end
end

-- A flash of light over everything. (`much`: 0.2 is plenty.)
function Mood.flash(much: number)
	flash = math.max(flash, much)
end

-- A cocoon being opened outside (Controllers/Reveal): the evening it opens in, over whatever light there is, for
-- as long as it's asked for; and then what was under it, just as it would have been.
function Mood.film(light: Light)
	own = own or read()
	write(light, 0)
end
function Mood.filmed()
	local under = now_ or own
	if under then
		write(under, 0)
	end
end
Mood.mix = mix

-- The island's own light again.
function Mood.back()
	flash = 0
	if own and now_ then
		write(own, 0)
	end
	now_ = nil
end

return Mood
