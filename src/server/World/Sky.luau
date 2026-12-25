--!strict
-- The light everything is seen in: a bright afternoon with soft violet shadows, a touch more colour
-- than life, and just enough glow for the neon to look lit.

local Lighting = game:GetService("Lighting")
local rgb = Color3.fromRGB

local Sky = {}

local function effect(class: string, props: { [string]: any })
	local e: any = Lighting:FindFirstChildOfClass(class) or Instance.new(class)
	for k, v in props do
		e[k] = v
	end
	e.Parent = Lighting
end

function Sky.set()
	Lighting.ClockTime = 14.2
	Lighting.GeographicLatitude = 28
	Lighting.Brightness = 2.6
	Lighting.Ambient = rgb(118, 110, 150)
	Lighting.OutdoorAmbient = rgb(140, 134, 172)
	Lighting.ColorShift_Top = rgb(255, 244, 224)
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.5
	Lighting.ExposureCompensation = 0.1
	Lighting.GlobalShadows = true
	effect("Atmosphere", { Density = 0.24, Offset = 0.1, Color = rgb(206, 224, 255), Decay = rgb(255, 214, 236), Glare = 0.1, Haze = 0.9 })
	effect("ColorCorrectionEffect", { Saturation = 0.14, Contrast = 0.06, Brightness = 0.01, TintColor = rgb(255, 252, 248) })
	effect("BloomEffect", { Intensity = 0.35, Size = 18, Threshold = 1.6 })
	effect("SunRaysEffect", { Intensity = 0.04, Spread = 0.6 })
end

return Sky
