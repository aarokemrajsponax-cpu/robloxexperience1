--!strict
-- (Build 113) Each game has its own air. When a guest steps into an attraction the picture eases
-- (over a second and a half) into that game's grade, and back to the house's own when they leave:
--   Steal a Luxe     cool, a little blue, crisp: a night-time gallery job
--   The Basement     warm amber and deeper shadows: down where the stone is
--   The Executive    cold steel, a touch of extra contrast: the boardroom on lockdown
-- The Grand Ballroom and the Island already light themselves (GalaView, IslandView), so here they
-- stay neutral. Only this screen's picture changes, never what happens; a phone (UI/Quality "lite")
-- gets the grade without the extra haze.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local AttractionList = require(ReplicatedStorage.Shared.Attractions)

local AreaMood = {}

export type Mood = { tint: Color3, saturation: number, contrast: number, brightness: number, haze: number }

local NEUTRAL: Mood = { tint = Color3.new(1, 1, 1), saturation = 0, contrast = 0, brightness = 0, haze = 0 }

AreaMood.Moods = {
	luxe = { tint = Color3.fromRGB(232, 242, 255), saturation = -0.04, contrast = 0.08, brightness = 0, haze = 0.08 },
	basement = { tint = Color3.fromRGB(255, 236, 210), saturation = 0.06, contrast = 0.12, brightness = -0.02, haze = 0.12 },
	executive = { tint = Color3.fromRGB(236, 240, 248), saturation = -0.08, contrast = 0.14, brightness = 0, haze = 0.06 },
} :: { [string]: Mood }

-- Which mood a guest is in: their attraction's (or the house's own).
function AreaMood.moodFor(attraction: string?): Mood
	return if attraction then (AreaMood.Moods[attraction] or NEUTRAL) else NEUTRAL
end

local grade: ColorCorrectionEffect? = nil
local current = "none"

local function ensure(): ColorCorrectionEffect
	local g = grade
	if g and g.Parent == Lighting then
		return g
	end
	local n = Instance.new("ColorCorrectionEffect")
	n.Name = "AreaMood"
	n.Parent = Lighting
	grade = n
	return n
end

local function lite(): boolean
	local ok, level = pcall(function()
		return require(script.Parent.Parent.UI.Quality).level()
	end)
	return ok and level == "lite"
end

function AreaMood.apply(key: string, mood: Mood)
	if key == current then
		return
	end
	current = key
	local g = ensure()
	local info = TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	TweenService:Create(g, info, {
		TintColor = mood.tint,
		Saturation = mood.saturation,
		Contrast = mood.contrast,
		Brightness = mood.brightness,
	}):Play()
	-- A breath of haze on top of whatever Atmosphere the house already has (never our own).
	if not lite() then
		local air = Lighting:FindFirstChildOfClass("Atmosphere")
		if air then
			local base = air:GetAttribute("MoodBase")
			if type(base) ~= "number" then
				base = air.Haze
				air:SetAttribute("MoodBase", base)
			end
			TweenService:Create(air, info, { Haze = (base :: number) + mood.haze }):Play()
		end
	end
end

AreaMood.current = function(): string
	return current
end

function AreaMood.refresh()
	local player = Players.LocalPlayer
	local a = player:GetAttribute(AttractionList.ATTRIBUTE)
	local id = if type(a) == "string" and AreaMood.Moods[a] then a else "none"
	AreaMood.apply(id, AreaMood.moodFor(if type(a) == "string" then a else nil))
end

function AreaMood.start()
	local player = Players.LocalPlayer
	player:GetAttributeChangedSignal(AttractionList.ATTRIBUTE):Connect(AreaMood.refresh)
	AreaMood.refresh()
end

return AreaMood
