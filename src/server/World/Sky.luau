--!strict
-- The light everything is seen in: a clear afternoon with the sun getting lower, real clouds, real water,
-- and just enough glow for lit things to look lit.

local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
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
	-- (Roblox's newest light, where the device can carry it: real shadows, and whatever's polished shows the
	-- sky. It steps down by itself on a phone. Asked for politely: an older Studio hasn't got it.)
	pcall(function()
		local l: any = Lighting
		l.LightingStyle = (Enum :: any).LightingStyle.Realistic
		l.PrioritizeLightingQuality = true
	end)
	Lighting.ClockTime = 15.1
	Lighting.GeographicLatitude = 28
	Lighting.Brightness = 3
	Lighting.Ambient = rgb(74, 76, 92)
	Lighting.OutdoorAmbient = rgb(108, 114, 134)
	Lighting.ColorShift_Top = rgb(255, 232, 196)
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 1
	Lighting.ShadowSoftness = 0.18
	Lighting.ExposureCompensation = 0.08
	Lighting.GlobalShadows = true
	local ground = Workspace:FindFirstChildOfClass("Terrain")
	if ground then
		local clouds: any = ground:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
		clouds.Cover, clouds.Density, clouds.Color = 0.56, 0.4, rgb(255, 250, 244)
		clouds.Parent = ground
	end
	effect("Atmosphere", { Density = 0.26, Offset = 0.18, Color = rgb(206, 214, 226), Decay = rgb(120, 162, 220), Glare = 0.25, Haze = 1.2 })
	effect("ColorCorrectionEffect", { Saturation = 0.14, Contrast = 0.14, Brightness = 0, TintColor = rgb(255, 250, 242) })
	effect("BloomEffect", { Intensity = 0.42, Size = 28, Threshold = 1.35 })
	effect("SunRaysEffect", { Intensity = 0.09, Spread = 0.75 })
end

-- The sea, its top at `at`: it moves, and shows the sky.
function Sky.sea(at: Vector3, across: number)
	local ground = Workspace:FindFirstChildOfClass("Terrain")
	if not ground then
		return
	end
	pcall(function()
		ground.WaterColor = rgb(28, 104, 150)
		ground.WaterReflectance = 0.7
		ground.WaterTransparency = 0.45
		ground.WaterWaveSize = 0.2
		ground.WaterWaveSpeed = 9
		ground:FillCylinder(CFrame.new(at - Vector3.new(0, 3, 0)), 6, across, Enum.Material.Water)
	end)
end

return Sky
