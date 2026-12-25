-- Not a test: how much each place costs. lune run tests/count.luau
local Load = require("./load")
local W = Load.dm:GetService("Workspace")
local Lobby = Load.module("src/server/World/Lobby")
local Kit = Load.module("src/shared/Kit")
local Seasons, Festival = Load.module("src/shared/Seasons"), Load.module("src/server/World/Festival")
local Room, Arena = Load.module("src/shared/Room"), Load.module("src/server/World/Arena")
local function count(name, root)
	local n = { parts = 0, lights = 0, shadows = 0, neon = 0, glass = 0, textures = 0, solid = 0, guis = 0 }
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			n.parts += 1
			if d.CastShadow and d.Transparency < 1 then n.shadows += 1 end
			if d.CanCollide then n.solid += 1 end
			if d.Material.Name == "Neon" then n.neon += 1 elseif d.Material.Name == "Glass" then n.glass += 1 end
		elseif d:IsA("Light") then n.lights += 1 elseif d:IsA("Texture") then n.textures += 1 elseif d:IsA("SurfaceGui") then n.guis += 1 end
	end
	local line = name
	for _, k in { "parts", "solid", "shadows", "lights", "neon", "glass", "textures", "guis" } do
		line ..= ("  %s %d"):format(k, n[k])
	end
	print(line)
end
Lobby.build(W)
count("one base        ", W.Lobby.Bases.Base1)
count("island and bases", W.Lobby)
Festival.set(W.Lobby, Seasons.byId.winter)
count("  and a season  ", W.Lobby)
Load.module("src/server/World/Gate").build(W.Lobby)
count("  and the gate  ", W.Lobby)
-- What's left once a screen has put away what's too far off to see (client/Views/Near).
local function seen(name, eye)
	local n = 0
	for _, d in W.Lobby:GetDescendants() do
		if d:IsA("BasePart") then
			n += 1
		elseif d:GetAttribute("Near") and (d:GetAttribute("At") - eye).Magnitude > d:GetAttribute("Near") then
			for _, p in d:GetDescendants() do
				n -= if p:IsA("BasePart") then 1 else 0
			end
		end
	end
	print(name .. "  parts " .. n)
end
local Plot = Load.module("src/shared/Plot")
seen("  from the middle", Plot.CENTRE + Load.Vector3.new(0, 8, 30))
seen("  from indoors   ", Plot.frame(3) * Load.Vector3.new(0, 8, -40))
seen("  from the arena ", Load.Vector3.new(0, 10, 0))
for _, name in Room.ORDER do
	Room.use(name)
	if not W:FindFirstChild("Arena") then
		Arena.build(W)
	else
		Arena.show(name)
	end
	count(name, W.Arena)
end
