-- The way up and the last of it (Shared/Climb, Views/Ride, Views/Finale): every kind, from one gate to all eight, and
-- every size there is. It always ends, a press always hurries it and Skip always ends it; the odds it stops on are the
-- pet's own, and it's never said to be rarer or bigger than it is; the screen never flashes more than three times a
-- second; and nothing of it's left behind.
--   lune run tests/ride.luau
local Load = require("./load")
local check = Load.check
local Instance, CFrame, Vector2 = Load.Instance, Load.CFrame, Load.roblox.Vector2
local Climb, Pets, Config, Short = Load.module("src/shared/Climb"), Load.module("src/shared/Pets"), Load.module("src/shared/Config"), Load.module("src/shared/Short")
Load.services.UserInputService = { TouchEnabled = false, MouseEnabled = true, IsKeyDown = function() return false end }
local Reveal, Finale = Load.module("src/client/Controllers/Reveal"), Load.module("src/client/Views/Finale")
local Effects, Look, Plot = Load.module("src/client/Fx/Effects"), Load.module("src/client/UI/Look"), Load.module("src/shared/Plot")
local Workspace = Load.dm:GetService("Workspace")

-- What's planned.
do
	local bad = nil
	for name in Config.Rarities do
		for gates = 1, Climb.MOST do
			local plan = Climb.plan(name, "pup", gates)
			if #plan.road ~= math.max(gates, Climb.LEAST[name] or 3) or #plan.road - plan.open ~= gates or #plan.down == 0 then
				bad = bad or name .. " " .. gates
			end
		end
	end
	check("a realm for every gate, whatever kind it is, and a way down again", bad == nil, bad)
	local was, up = 0, true
	for k = 1, Climb.MOST do
		for t = 0, 1, 0.25 do
			local m = Climb.metres(k, t)
			up, was = up and m >= was, m
		end
	end
	check("it only ever gets higher", up)
	check("somebody's first is a taste of it: two realms at most, and nothing after", #Climb.plan("Blessed", "swan", 8, true).road == 2 and #Climb.plan("Blessed", "swan", 8, true).ladder == 0)
end

-- What's said of the odds: always up, never past what they are, and there at the last.
do
	local bad = nil
	for _, pet in Pets.list do
		for _, finish in { "", "Gold", "Starlit" } do
			local one = Pets.oneIn(pet.id, if finish == "" then nil else finish)
			local blows, long = Finale.blows(pet.rarity, one, nil)
			local was = 0
			for k, b in blows do
				if one and (b.odds == nil or b.odds < was or b.odds > one or (k == #blows and b.odds ~= one)) then
					bad = bad or string.format("%s %s: %s of %s", pet.id, finish, tostring(b.odds), tostring(one))
				end
				was = b.odds or 0
				if k > 1 and b.at - blows[k - 1].at < 1 / 3 - 0.001 then
					bad = bad or pet.id .. ": too quick for anybody's eyes"
				end
			end
			if long > 5 or long <= blows[#blows].at then
				bad = bad or string.format("%s: %.1f seconds of it", pet.id, long)
			end
		end
	end
	check("the odds climb to exactly the pet's own, never past them, and no more than three blows a second", bad == nil, bad)
end

local gui = Instance.new("PlayerGui")
Look.scale = 1
Reveal.mount(gui, Vector2.new(1280, 720))
local camera = Instance.new("Camera")
camera.ViewportSize, camera.FieldOfView = Vector2.new(1280, 720), 70
local Lighting, Colour = Load.dm:GetService("Lighting"), Load.roblox.Color3.new(0.5, 0.5, 0.5)
for name, x in { ClockTime = 14.2, Brightness = 2, Ambient = Colour, OutdoorAmbient = Colour, ColorShift_Top = Colour, ExposureCompensation = 0 } do
	Lighting[name] = x
end
local over = 0
Reveal.onDone = function()
	over += 1
end
local function left()
	local n = 0
	for _, d in Workspace:GetChildren() do
		if d.Name ~= "Effects" and d.Name ~= "Sounds" and d.Name ~= "Terrain" and not d:IsA("Camera") then
			n += 1
		end
	end
	return n
end
local function part(name)
	return gui.Reveal:FindFirstChild(name, true)
end
local flashes, worst = {}, 0
local function step(dt)
	Load.clock += dt
	Reveal.step(Load.clock, dt, camera)
	Effects.step(camera, dt)
	local flash = part("Flash")
	local up = gui.Reveal.Enabled and flash.BackgroundTransparency < 0.75
	if up and not flashes.up then
		table.insert(flashes, Load.clock)
		while flashes[1] < Load.clock - 1 do
			table.remove(flashes, 1)
		end
		worst = math.max(worst, #flashes)
	end
	flashes.up = up
end

-- One of each kind, its finest pet and its plainest, a good many gates and sizes.
local before = left()
local sizes = { [0] = false }
for name in (Config.Sizes or {}) do
	table.insert(sizes, name)
end
table.sort(sizes, function(a, b)
	return tostring(a) < tostring(b)
end)
local kinds = {}
for _, pet in Pets.list do
	local k = kinds[pet.rarity] or {}
	kinds[pet.rarity] = k
	table.insert(k, pet)
end
local function go(pet, gates, size, how)
	Load.clock += 60
	local was, t = over, 0
	Reveal.start({ nest = 2, rarity = pet.rarity, id = pet.id, uid = 7, new = false, out = true, size = size or nil, luck = { gates = gates, times = 9 ^ gates } }, Plot.frame(1))
	while Reveal.running() and t < 60 do
		t += 1 / 30
		if how == "press" and math.floor(t / 0.12) > math.floor((t - 1 / 30) / 0.12) then
			Reveal.skip()
		end
		step(1 / 30)
	end
	for _ = 1, 50 do
		step(1 / 30)
	end
	return t, over - was == 1 and left() == before and not gui.Reveal.Enabled
end
do
	local bad, most, hurried, n = nil, 0, 0, 0
	for name, list in kinds do
		n += 1
		table.sort(list, function(a, b)
			return (Pets.oneIn(a.id) or 0) < (Pets.oneIn(b.id) or 0)
		end)
		for k, pet in { list[1], list[#list] } do
			local gates = ({ 1 + n % 4, 8 })[k]
			local size = sizes[(n + k) % (#sizes + 1)]
			-- (The finest of each left to itself, all eight gates; the plainest by somebody in a hurry; and a few both ways.)
			if k == 2 then
				local t, ok = go(pet, gates, size, nil)
				most = math.max(most, t)
				if not ok or t > 40 then
					bad = bad or string.format("%s %s, %d gates, %s: %.1f", name, pet.id, gates, tostring(size), t)
				end
			end
			if k == 1 or n % 4 == 0 then
				local quick, fine = go(pet, gates, size, "press")
				hurried = math.max(hurried, quick)
				if not fine or quick > 13 then
					bad = bad or string.format("%s %s, %d gates, hurried: %.1f", name, pet.id, gates, quick)
				end
			end
		end
	end
	check(string.format("every kind, up to all eight gates, and back: %.0f seconds at the very most, %.1f for somebody hammering on it; nothing left behind", most, hurried), bad == nil, bad)
	check(string.format("and never more than three flashes in a second (%d)", worst), worst <= 3)
end

-- Skip, at any moment of it, is the end of the trip.
do
	local bad = nil
	local pet = kinds.Blessed[#kinds.Blessed]
	for k = 1, 12 do
		Load.clock += 60
		Reveal.start({ nest = 1, rarity = "Blessed", id = pet.id, uid = 9, new = false, out = true, luck = { gates = 8, times = 9 ^ 8 } }, Plot.frame(1))
		for _ = 1, 12 + k * k * 2 do
			step(1 / 30)
		end
		if Reveal.at() == "ride" then
			Reveal.leap()
			for _ = 1, 24 do
				step(1 / 30)
			end
			if Reveal.at() == "ride" then
				bad = bad or k
			end
		end
		Reveal.stop(camera)
		step(1 / 30)
		if left() ~= before then
			bad = bad or "left behind at " .. k
		end
	end
	check("Skip ends the trip, whenever it's pressed", bad == nil, bad)
end
Load.done()
