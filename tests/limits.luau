-- Everything that's built, held up against what Roblox can really show: letters no taller than it
-- draws, parts no bigger than it allows, nothing left loose to fall, and not too much of anything
-- for a phone.

local Load = require("./load")
local check = Load.check
local Workspace = Load.dm:GetService("Workspace")
Load.module("src/server/Main")

local bad: { [string]: { string } } = {}
local function note(kind, d, about)
	bad[kind] = bad[kind] or {}
	table.insert(bad[kind], d.Name .. " in " .. (if d.Parent then d.Parent.Name else "?") .. " " .. tostring(about))
end
local function none(name, kind)
	local list = bad[kind] or {}
	check(name, #list == 0, #list .. ": " .. table.concat(list, "; ", 1, math.min(6, #list)))
end

local function walk(top)
	local n = { parts = 0, shadows = 0, solid = 0, lights = 0, signs = 0, clouds = 0 }
	for _, d in top:GetDescendants() do
		if d:IsA("BasePart") then
			local s, at = d.Size, d.CFrame.Position
			n.parts += 1
			n.shadows += if d.CastShadow and d.Transparency < 1 then 1 else 0
			n.solid += if d.CanCollide then 1 else 0
			if math.max(s.X, s.Y, s.Z) > 2048 or math.min(s.X, s.Y, s.Z) < 0.05 then
				note("size", d, s)
			end
			if at ~= at or at.Magnitude > 50000 then
				note("place", d, at)
			end
			if not d.Anchored and not string.find(d.Name, "^Mover") then
				note("loose", d, "")
			end
		elseif d:IsA("TextLabel") or d:IsA("TextButton") then
			if d.TextSize > 100 then
				note("text", d, d.TextSize)
			end
		elseif d:IsA("ParticleEmitter") then
			n.clouds += 1
			for _, k in d.Size.Keypoints do
				if k.Value > 10 then
					note("sparks", d, k.Value)
				end
			end
		elseif d:IsA("Light") then
			n.lights += 1
			if d.Range > 60 then
				note("light", d, d.Range)
			end
		elseif d:IsA("SurfaceGui") or d:IsA("BillboardGui") then
			n.signs += 1
		end
	end
	return n
end

-- (Everything there is. What a phone really draws is less, since each screen puts away the little things
-- it's too far off to see: that's checked further down.)
local most = {
	Lobby = { parts = 15000, shadows = 700, solid = 1500, lights = 24, signs = 220 },
	Arena = { parts = 3400, shadows = 260, solid = 420, lights = 24, signs = 60 },
	Domain = { parts = 2600, shadows = 260, solid = 420, lights = 24, signs = 60 },
}
for _, top in Workspace:GetChildren() do
	local n = walk(top)
	local limit = most[top.Name]
	if limit then
		for what, much in limit do
			check(string.format("%s: %s, at most %d", top.Name, what, much), n[what] <= much, n[what])
		end
	end
	if top:IsA("Model") and limit then
		check(top.Name .. " is sent whole", top.ModelStreamingMode.Name == "Persistent")
	elseif limit then
		check(top.Name .. " is sent whole", false, "it's a " .. top.ClassName)
	end
end
for _, stored in Load.dm:GetService("ReplicatedStorage"):GetChildren() do
	if stored.Name == "Arenas" then
		walk(stored)
	end
end
none("no letters taller than Roblox draws", "text")
none("no part bigger or thinner than Roblox allows", "size")
none("nothing built nowhere", "place")
none("nothing left loose to fall", "loose")
none("no sparks bigger than Roblox draws", "sparks")
none("no light reaches further than Roblox lets it", "light")

-- In Studio, whatever goes wrong is shown in a box; in the real game, never.
do
	local MessageType = require("@lune/roblox").Enum.MessageType
	local heard, studio = Load.signal(), false
	Load.services.LogService = {
		MessageOut = heard,
		GetLogHistory = function()
			return {
				{ message = "an old one", messageType = MessageType.MessageError, timestamp = os.time() - 100 },
				{ message = "just before", messageType = MessageType.MessageError, timestamp = os.time() },
			}
		end,
	}
	Load.services.RunService.IsStudio = function()
		return studio
	end
	local Trouble = Load.module("src/shared/Trouble")
	local screen = require("@lune/roblox").Instance.new("Folder")
	Trouble.server()
	Trouble.client(screen)
	heard:Fire("oh no", MessageType.MessageError)
	Load.attributes()
	check("players never see the trouble box", #screen:GetChildren() == 0)
	studio = true
	Trouble.client(screen)
	Trouble.server()
	Load.attributes()
	local function said()
		return screen.Trouble.Box.What.Text
	end
	check("it shows what went wrong as the game started, and nothing older", string.find(said(), "just before", 1, true) ~= nil and not string.find(said(), "an old one", 1, true))
	heard:Fire("Ready.", MessageType.MessageOutput)
	heard:Fire("a slow script", MessageType.MessageWarning)
	heard:Fire("[Snatch a Cocoon] Something went wrong in the screen", MessageType.MessageWarning)
	Load.attributes()
	check("...and what's caught, but not every little message", string.find(said(), "the screen", 1, true) ~= nil and string.find(said(), "(server)", 1, true) ~= nil and not string.find(said(), "slow", 1, true) and not string.find(said(), "Ready", 1, true))
	for k = 1, 20 do
		heard:Fire(string.rep("x", 900) .. k, MessageType.MessageError)
	end
	Load.attributes()
	check("it never fills the screen", #said() < 2600, #said())
end
-- Connecting Studio to this. Rojo can't write some settings (it marks them in red, on the owner's
-- screen), and it always finds one of those in a Workspace: so the project says nothing about it, and the
-- whole map reaches everyone because each place in it says so itself.
do
	local fs, serde = require("@lune/fs"), require("@lune/serde")
	local tree = serde.decode("json", fs.readFile("default.project.json")).tree
	check("nothing in the project that Rojo can't put into Studio", tree.Workspace == nil and tree.ServerScriptService ~= nil)
	local loose = {}
	for _, d in Workspace:GetChildren() do
		if not d:IsA("Model") or d.ModelStreamingMode ~= Load.roblox.Enum.ModelStreamingMode.Persistent then
			table.insert(loose, d.Name .. " (" .. d.ClassName .. ")")
		end
	end
	check("the whole map reaches everyone, whatever the place is set to", #loose == 0 and Workspace:FindFirstChild("Lobby") ~= nil, table.concat(loose, ", "))
end

-- What a screen draws, once it's put away the little things that are too far off to see.
do
	local V = Load.roblox.Vector3.new
	local Near, Plot = Load.module("src/client/Views/Near"), Load.module("src/shared/Plot")
	local Arena, Room = Load.module("src/server/World/Arena"), Load.module("src/shared/Room")
	local odd, groups = {}, 0
	local function sound(top)
		for _, d in top:GetDescendants() do
			if d:GetAttribute("Near") then
				groups += 1
				for _, p in d:GetDescendants() do
					for name in p:GetAttributes() do
						if name ~= "Tree" then
							table.insert(odd, p.Name .. " has " .. name)
						end
					end
				end
			end
		end
	end
	sound(Workspace)
	sound(Load.dm:GetService("ReplicatedStorage"))
	check("nothing a script moves is among the little things", #odd == 0 and groups > 100, groups .. ": " .. table.concat(odd, ", ", 1, math.min(5, #odd)))
	local function parts(...)
		local n = 0
		for _, name in { ... } do
			for _, d in Workspace[name]:GetDescendants() do
				n += if d:IsA("BasePart") then 1 else 0
			end
		end
		return n
	end
	local clock = 1000
	local function look(eye)
		for _ = 1, 200 do
			clock += 1 / 60
			Near.step(clock, eye)
		end
	end
	local all, field = parts("Lobby"), parts("Arena")
	look(Plot.CENTRE + V(0, 8, 30))
	check("from the island, the arena is hardly there", parts("Arena") <= field * 0.4, parts("Arena") .. " of " .. field)
	check("from the plaza, a third of the island's pieces are put away", parts("Lobby") <= all * 0.75 and parts("Lobby") <= 10800, parts("Lobby") .. " of " .. all)
	local house = Workspace.Lobby.Bases.Base3
	check("...and what's inside a house down the road", house:FindFirstChild("Inside") == nil)
	look(Plot.frame(3) * V(0, 8, -40))
	check("walk in, and it's all there", house:FindFirstChild("Inside") ~= nil and #house.Inside:GetChildren() > 50)
	check("...without the rest of the street", parts("Lobby") <= 11800, parts("Lobby"))
	for _, name in Room.ORDER do
		Arena.show(name)
		clock += 6
		look(V(0, 24, 128))
		look(V(0, 10, 0))
		local middle = parts("Arena")
		look(V(0, 24, 128))
		check(name .. ": from the stand, the far side's little things are put away, and most of the island", parts("Arena") < middle and parts("Lobby") <= 5600, parts("Arena") .. " and " .. parts("Lobby"))
		look(V(0, 10, 0))
		check("...and come back", parts("Arena") == middle)
		check("...with less on the screen in all than before there was so much to see (9,400)", parts("Arena") + parts("Lobby") <= 9000, parts("Arena") + parts("Lobby"))
	end
	look(Plot.CENTRE + V(0, 8, 30))
	Arena.show(Room.ORDER[1])
	clock += 6
	look(V(80, 8, 80))
	check("an arena that was put away comes back with its little things", #Workspace.Arena.Small:GetChildren() > 8, #Workspace.Arena.Small:GetChildren())
end
Load.done()
