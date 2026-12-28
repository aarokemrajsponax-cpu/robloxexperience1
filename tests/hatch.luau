-- What's shown while a cocoon opens: every pet there is, plain, golden and starlit. That it's the truth,
-- that it only ever goes up, and that it runs from end to end and leaves nothing behind.
local Load = require("./load")
local Draw = require("./draw")
local check = Load.check
local Instance, CFrame, Vector2, Vector3 = Load.Instance, Load.CFrame, Load.roblox.Vector2, Load.Vector3
local Roll, Pets, Config = Load.module("src/shared/Roll"), Load.module("src/shared/Pets"), Load.module("src/shared/Config")
local Films, Reveal = Load.module("src/client/Views/Films"), Load.module("src/client/Controllers/Reveal")
local Effects, Look, Plot = Load.module("src/client/Fx/Effects"), Load.module("src/client/UI/Look"), Load.module("src/shared/Plot")
local Workspace = Load.dm:GetService("Workspace")

local function planned(pet, uid, finish)
	local film = Films.list[pet.rarity]
	return Roll.plan(pet.rarity, pet.id, uid, finish, film and film.burst, film ~= nil and film.away)
end

-- A pet looks up at whoever comes near, and jumps up at the first sight of them; and nobody there, or
-- somebody a long way off, is nothing to it.
do
	local PetView = Load.module("src/client/Views/PetView")
	local wrong = {}
	for _, id in { "pup", "tabby", "owl", "axolotl", "whale", "jelly", "dragon", "nova" } do
		local view = PetView.make(id, Workspace)
		local at, now = CFrame.new(40, 0, 0), 100
		local function go(seconds, you)
			local jumped = 0
			for _ = 1, seconds * 30 do
				now += 1 / 30
				PetView.pose(view, at, now, 0, you)
				jumped = math.max(jumped, now - view.glad)
			end
			local j = view.rig.joints.head
			local facing = if view.neck and j then (at * j.weld.C0).LookVector else view.rig.root.CFrame.LookVector
			return math.atan2(-facing.X, -facing.Z)
		end
		go(1, Vector3.new(40, 3, -40))
		local alone = view.heed
		-- (Ahead of it and to its left.)
		local left = go(2, Vector3.new(36, 5, -6))
		local met, first = view.heed, view.glad
		local right = go(2, Vector3.new(44, 5, -6))
		go(3, nil)
		if alone > 0.01 or met < 0.95 or first < 0 or view.heed > 0.01 or left < right + 0.25 or view.glad ~= first then
			table.insert(wrong, string.format("%s %.2f %.2f %.2f %.2f", id, alone, met, left, right))
		end
		view.model:Destroy()
	end
	check("a pet turns to look at whoever comes near, and leaves off when they've gone", #wrong == 0, table.concat(wrong, ", "))
end

-- The plan.
do
	local finer, down, wrong, early, longest, other = nil, nil, nil, nil, 0, nil
	for _, pet in Pets.list do
		for _, finish in { "", "Gold", "Starlit" } do
			for uid = 1, 6 do
				local f = if finish ~= "" then finish else nil
				local p = planned(pet, uid, f)
				local say, order, was, at = pet.id .. " " .. finish, Config.Rarities[pet.rarity].order, 0, 0
				for k, b in p.beats do
					if Config.Rarities[b.rarity].order > order or Pets.byId[b.id].rarity ~= b.rarity then
						finer = say
					end
					if (b.one or was) < was or b.at <= at and k > 1 then
						down = say
					end
					was, at = b.one or was, b.at
					if b.what == "climb" and b.one ~= Pets.cocoonIn(b.rarity) then
						wrong = say
					end
					if (b.what == "shape" or b.what == "own") and b.id == pet.id and #Pets.byRarity[pet.rarity] > 1 then
						other = say
					end
				end
				local last = p.beats[#p.beats]
				if p.lock and (last.what ~= "lock" or last.id ~= pet.id or last.one ~= Pets.oneIn(pet.id, nil)) then
					wrong = say
				end
				if p.stamp < (p.lock or p.burst) or p.burst <= p.own or p.lock and p.burst - p.lock < 0.7 then
					early = say
				end
				longest = math.max(longest, p.burst)
			end
		end
	end
	check("no kind finer than what's in it is ever named, and every shape is one of the kind that's up", finer == nil, finer)
	check("...the odds only ever go up", down == nil, down)
	check("...they're the real ones, and it stops on the pet it is", wrong == nil, wrong)
	check("...which isn't shown before then", other == nil, other)
	check("...with time to see it before it opens", early == nil, early)
	check("the longest there is to wait is " .. string.format("%.1f", longest) .. " seconds", longest < 8.6)
	check("an ordinary one's quick", planned(Pets.byId.pup, 1).burst < 3)
end
do
	local lucky, all = 0, 0
	for _, pet in Pets.list do
		local r = Config.Rarities[pet.rarity]
		if r.chance > 0 then
			local one = 1 / Pets.oneIn(pet.id, nil)
			all += one
			lucky += if Roll.luck(pet.id, nil) > 0 then one else 0
		end
	end
	check(string.format("LUCKY! is said of %.0f%% of plain ones: seldom enough to mean it", lucky / all * 100), lucky / all < 0.14 and lucky / all > 0.05)
	check("golden is always more than lucky, and starlit's as lucky as it gets", (function()
		for _, pet in Pets.list do
			if Roll.luck(pet.id, "Starlit") < 2 or Roll.luck(pet.id, "Gold") < 1 or Roll.luck(pet.id, "Gold") < Roll.luck(pet.id, nil) then
				return false
			end
		end
		return Roll.luck("swan", "Starlit") == 3 and Roll.luck("pup", nil) == 0 and Roll.luck("phoenix", nil) == 1
	end)())
end

-- All of them, opened: straight through, then in a hurry, then with calm effects on.
local gui = Instance.new("PlayerGui")
Look.scale = 1
Reveal.mount(gui, Vector2.new(1280, 720))
local camera = Instance.new("Camera")
camera.ViewportSize, camera.FieldOfView = Vector2.new(1280, 720), 70
local over = 0
local stand = CFrame.new(Plot.Spots[4]) * CFrame.Angles(0, math.pi, 0)
Reveal.stand = function(e)
	return if e.uid % 3 == 0 then nil else stand
end
Reveal.onDone = function()
	over += 1
end
local home = CFrame.new(3, 12, 4)
local function left()
	local n = 0
	for _, d in Workspace:GetChildren() do
		if d.Name ~= "Effects" and d.Name ~= "Terrain" and not d:IsA("Camera") then
			n += 1
		end
	end
	return n
end
local function open(pet, uid, finish, press, step)
	camera.CFrame, camera.CameraType = home, Load.roblox.Enum.CameraType.Custom
	Reveal.start({ nest = uid % 4 + 1, rarity = pet.rarity, id = pet.id, uid = uid, new = uid % 2 == 0, out = true, finish = finish }, Plot.frame(1))
	local t, was = 0, over
	while Reveal.running() and t < 24 do
		t += step
		Load.clock += step
		if press and math.floor(t / press) > math.floor((t - step) / press) then
			Reveal.skip()
		end
		Reveal.step(Load.clock, step, camera)
		Effects.step(camera, step)
	end
	return t, over - was
end
local before = left()
for k, how in { { "straight through", nil, 1 / 30 }, { "by somebody in a hurry", 0.35, 1 / 30 }, { "on something very slow, with calm effects", nil, 0.22 } } do
	local bad, most = nil, 0
	Effects.calm = k == 3
	for n, pet in Pets.list do
		local finish = ({ [0] = nil, "Gold", "Starlit" })[(n + k) % 3]
		local t, done = open(pet, n + k, finish, how[2], how[3])
		most = math.max(most, t)
		if done ~= 1 or t >= 24 or (camera.CFrame.Position - home.Position).Magnitude > 0.05 or camera.CameraType.Name ~= "Custom" or left() ~= before or Draw.on(gui, "Reveal").Parent == nil or gui.Reveal.Enabled then
			bad = bad or string.format("%s %s: %gs, done %d, %d left behind", pet.id, tostring(finish), t, done, left() - before)
		end
	end
	check(string.format("every pet, opened %s (%.1f seconds at most): done once each, the camera back, nothing left behind", how[1], most), bad == nil, bad)
end
Effects.calm = false
-- Several at once.
do
	local was = over
	for n = 1, 4 do
		Reveal.start({ nest = n, rarity = "Common", id = "pup", uid = 100 + n, new = false, out = true }, Plot.frame(1))
	end
	local t = 0
	while Reveal.running() and t < 60 do
		t += 1 / 30
		Load.clock += 1 / 30
		Reveal.step(Load.clock, 1 / 30, camera)
		Effects.step(camera, 1 / 30)
	end
	check(string.format("four in a row, one after another (%.0f seconds left to itself)", t), over - was == 4 and t < 30 and left() == before)
end
-- Left in the middle of it, at any moment.
do
	local bad = nil
	for n = 1, 24 do
		local was = over
		camera.CFrame, camera.CameraType = home, Load.roblox.Enum.CameraType.Custom
		Reveal.start({ nest = 1, rarity = "Epic", id = "lynx", uid = 200 + n * 3 + 1, new = false, out = true, finish = "Gold" }, Plot.frame(1))
		for k = 1, n * 10 do
			Load.clock += 1 / 30
			if k == 130 then
				Reveal.skip()
			end
			Reveal.step(Load.clock, 1 / 30, camera)
		end
		Reveal.stop(camera)
		if over - was ~= 1 or left() ~= before or Reveal.running() or camera.CameraType.Name ~= "Custom" or gui.Reveal.Enabled then
			bad = bad or n * 10 .. " frames in"
		end
	end
	check("leaving in the middle of it, whenever that is, puts everything back and the pet on its stand", bad == nil, bad)
end
Load.done()
