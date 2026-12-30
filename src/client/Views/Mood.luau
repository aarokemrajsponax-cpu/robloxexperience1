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
	rich: number?, -- how strong its colours are (as strong as the island's, unless it says)
}

Mood.LIGHTS = {
	-- Waiting, and her coming in: a clear violet night.
	Night = { time = 0.6, bright = 1.9, ambient = rgb(84, 78, 116), outdoor = rgb(98, 90, 134), top = rgb(196, 184, 255), exposure = 0.26, air = 0.27, haze = 1.3, airColour = rgb(120, 98, 196), airFade = rgb(66, 50, 128), tint = rgb(250, 246, 255), contrast = 0.15, bloom = 0.52 },
	-- Her challenge: cold, and teal.
	Storm = { time = 0.6, bright = 1.8, ambient = rgb(64, 86, 126), outdoor = rgb(74, 100, 142), top = rgb(170, 230, 255), exposure = 0.22, air = 0.32, haze = 1.7, airColour = rgb(74, 130, 190), airFade = rgb(36, 58, 122), tint = rgb(240, 250, 255), contrast = 0.16, bloom = 0.54 },
	-- The last of it: dark, and rose.
	Fury = { time = 0.6, bright = 1.9, ambient = rgb(96, 60, 114), outdoor = rgb(110, 68, 128), top = rgb(255, 180, 230), exposure = 0.2, air = 0.36, haze = 2.1, airColour = rgb(150, 66, 158), airFade = rgb(70, 24, 92), tint = rgb(255, 242, 250), contrast = 0.18, bloom = 0.58 },
	-- Her last stand: hardly any light but the flowers'.
	Eclipse = { time = 0.6, bright = 1.1, ambient = rgb(66, 48, 92), outdoor = rgb(72, 50, 100), top = rgb(230, 150, 210), exposure = 0.06, air = 0.42, haze = 2.4, airColour = rgb(92, 38, 104), airFade = rgb(34, 12, 50), tint = rgb(255, 238, 248), contrast = 0.17, bloom = 0.6 },
	-- Morning, for whoever sent her home.
	Dawn = { time = 6.35, bright = 2.3, ambient = rgb(144, 124, 142), outdoor = rgb(166, 140, 152), top = rgb(255, 226, 190), exposure = 0.16, air = 0.28, haze = 1.6, airColour = rgb(244, 190, 178), airFade = rgb(176, 120, 170), tint = rgb(255, 250, 244), contrast = 0.09, bloom = 0.4 },
	-- By the open gate, on the island.
	Gate = { time = 17.75, bright = 2.0, ambient = rgb(108, 98, 140), outdoor = rgb(124, 112, 156), top = rgb(230, 200, 250), exposure = 0.1, air = 0.27, haze = 1.4, airColour = rgb(178, 150, 220), airFade = rgb(150, 116, 190), tint = rgb(252, 248, 255), contrast = 0.09, bloom = 0.36 },
	-- The arenas: the Garden late in the afternoon, the Observatory under the stars (lit well enough
	-- that nobody has to look for a cocoon in the dark), and the Oasis with the sun going down.
	Garden = { time = 15.9, bright = 3.1, ambient = rgb(72, 74, 88), outdoor = rgb(104, 108, 122), top = rgb(255, 228, 186), exposure = 0.12, air = 0.28, haze = 1.35, airColour = rgb(222, 226, 236), airFade = rgb(104, 152, 216), tint = rgb(255, 252, 246), contrast = 0.17, bloom = 0.42, rich = 0.08 },
	Observatory = { time = 0.4, bright = 2.4, ambient = rgb(84, 88, 128), outdoor = rgb(98, 104, 148), top = rgb(196, 208, 255), exposure = 0.2, air = 0.22, haze = 0.9, airColour = rgb(112, 120, 190), airFade = rgb(70, 74, 140), tint = rgb(250, 250, 255), contrast = 0.16, bloom = 0.5 },
	Oasis = { time = 16.9, bright = 3, ambient = rgb(92, 78, 82), outdoor = rgb(122, 102, 100), top = rgb(255, 218, 172), exposure = 0.16, air = 0.25, haze = 1.7, airColour = rgb(250, 204, 170), airFade = rgb(126, 118, 190), tint = rgb(255, 249, 240), contrast = 0.15, bloom = 0.42, rich = 0.1 },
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

-- (The game's own: opening a cocoon, and a round's last seconds, put one of their own over the top.)
local function find(class: string): any
	for _, e in Lighting:GetChildren() do
		if e.ClassName == class and e.Name ~= "RevealDark" and e.Name ~= "FinalLight" then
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
		rich = if colour then colour.Saturation else 0.1,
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
		colour.Saturation = m.rich or 0.12
	end
	if bloom then
		bloom.Intensity = m.bloom
	end
end
local function mix(a: Light, b: Light, t: number): Light
	local out: any = {}
	for name, value in a :: any do
		local to = (b :: any)[name] or value
		out[name] = if type(value) == "number" then value + (to - value) * t else value:Lerp(to, t)
	end
	-- (Round the clock the short way: never through noon.)
	local gap = ((b.time - a.time + 12) % 24) - 12
	out.time = (a.time + gap * t) % 24
	return out
end

-- Towards a light, over about `seconds`; nil for at once.
function Mood.to(name: string, dt: number, seconds: number?)
	local want = Mood.LIGHTS[name]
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

-- The island's own light again.
function Mood.back()
	flash = 0
	if own and now_ then
		write(own, 0)
	end
	now_ = nil
end

return Mood
