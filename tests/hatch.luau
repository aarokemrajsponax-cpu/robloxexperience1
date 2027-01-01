-- A cocoon being broken open: every pet there is, plain, golden and starlit. That what's shown is the truth and
-- only ever goes up, that a press always moves it on, and that it leaves nothing behind however it's left.
local Load = require("./load")
local Draw = require("./draw")
local check = Load.check
local Instance, CFrame, Vector2, Vector3 = Load.Instance, Load.CFrame, Load.roblox.Vector2, Load.Vector3
local Roll, Pets, Config = Load.module("src/shared/Roll"), Load.module("src/shared/Pets"), Load.module("src/shared/Config")
Load.services.UserInputService = { TouchEnabled = false, MouseEnabled = true, IsKeyDown = function() return false end }
local Reveal, Bodies = Load.module("src/client/Controllers/Reveal"), Load.module("src/server/Services/Bodies")
local Effects, Look, Plot = Load.module("src/client/Fx/Effects"), Load.module("src/client/UI/Look"), Load.module("src/shared/Plot")
local Workspace = Load.dm:GetService("Workspace")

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
	local finer, down, wrong, small = nil, nil, nil, nil
	local high = {}
	for _, pet in Pets.list do
		local about = Config.Rarities[pet.rarity]
		for _, slow in { false, true } do
			local p = Roll.plan(pet.rarity, pet.id, nil, slow)
			local was = 0
			for k, name in p.lights do
				local order = Config.Rarities[name].order
				if order > about.order then
					finer = pet.id
				end
				if order < was then
					down = pet.id
				end
				was = order
			end
			if p.lights[#p.lights] ~= pet.rarity or #p.lights > Roll.CRACKS or slow and (#p.lights ~= Roll.CRACKS or p.eye) then
				wrong = pet.id
			end
			high[pet.rarity] = if slow then high[pet.rarity] else p.high
		end
	end
	for k = 2, #Roll.LADDER do
		if high[Roll.LADDER[k]] <= high[Roll.LADDER[k - 1]] then
			small = Roll.LADDER[k]
		end
	end
	check("no light finer than what's in it ever comes out of one", finer == nil, finer)
	check("...it only ever goes up", down == nil, down)
	check("...and the last of it is what it is", wrong == nil, wrong)
	check("the finer it is, the bigger it comes out", small == nil, small)
	check("a Common's open at the first crack, and nothing looks out of it", #Roll.plan("Common", "pup").lights == 1 and not Roll.plan("Common", "pup").eye and Roll.plan("Rare", "koala").eye)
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

-- All of them, opened: straight through, then by somebody hammering on it, then very slowly with calm effects.
local gui = Instance.new("PlayerGui")
Look.scale = 1
Reveal.mount(gui, Vector2.new(1280, 720))
local camera = Instance.new("Camera")
camera.ViewportSize, camera.FieldOfView = Vector2.new(1280, 720), 70
local over = 0
local stand = Plot.frame(1) * CFrame.new(Plot.Spots[4]) * CFrame.Angles(0, math.pi, 0)
Reveal.stand = function(e)
	return if e.uid % 3 == 0 then nil else stand
end
Reveal.onDone = function()
	over += 1
end
local you = Bodies.bot("you", "You", Workspace, Load.roblox.Color3.new(1, 0.5, 0)).model
Reveal.who = function()
	return you
end
local home = CFrame.new(3, 12, 4)
local function left()
	local n = 0
	for _, d in Workspace:GetChildren() do
		if d.Name ~= "Effects" and d.Name ~= "Sounds" and d.Name ~= "Terrain" and not d:IsA("Camera") then
			n += 1
		end
	end
	return n
end
local Lighting, Colour = Load.dm:GetService("Lighting"), Load.roblox.Color3.new(0.5, 0.5, 0.5)
for name, x in { ClockTime = 14.2, Brightness = 2, Ambient = Colour, OutdoorAmbient = Colour, ColorShift_Top = Colour, ExposureCompensation = 0 } do
	Lighting[name] = x
end
local function part(name)
	return gui.Reveal:FindFirstChild(name, true)
end
local function lit()
	return Lighting.ClockTime
end
local function seen()
	for _, d in you:GetDescendants() do
		if d:IsA("BasePart") and d.LocalTransparencyModifier ~= 0 then
			return false
		end
	end
	return true
end
local flashes, worst = {}, 0
local function step(dt)
	Load.clock += dt
	Reveal.step(Load.clock, dt, camera)
	Effects.step(camera, dt)
	-- (How often the whole screen goes bright.)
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
local function start(pet, uid, finish)
	camera.CFrame, camera.CameraType = home, Load.roblox.Enum.CameraType.Custom
	Reveal.start({ nest = uid % 4 + 1, rarity = pet.rarity, id = pet.id, uid = uid, new = uid % 2 == 0, out = true, finish = finish }, Plot.frame(1))
end
-- Till it's theirs again; and then till the pet's on its stand.
local function run(press, dt)
	local t, was, card = 0, over, nil
	while Reveal.running() and t < 40 do
		t += dt
		if press and math.floor(t / press) > math.floor((t - dt) / press) then
			Reveal.skip()
		end
		step(dt)
		if part("Card").Visible then
			card = card or t
		end
	end
	local after = 0
	while (over == was or gui.Reveal.Enabled) and after < 4 do
		after += dt
		step(dt)
	end
	step(dt)
	return t, over - was, card or t
end
local before, day = left(), lit()
for k, how in { { "straight through", nil, 1 / 30 }, { "by somebody hammering on it", 0.12, 1 / 30 }, { "on something very slow, with calm effects", nil, 0.22 } } do
	local bad, most, long = nil, 0, {}
	Effects.calm = k == 3
	for n, pet in Pets.list do
		local finish = ({ [0] = nil, "Gold", "Starlit" })[(n + k) % 3]
		start(pet, n + k, finish)
		Load.clock += 60 -- (not one after another: those get quicker)
		local t, done, card = run(how[2], how[3])
		most = math.max(most, t)
		long[pet.rarity] = math.max(long[pet.rarity] or 0, card)
		if done ~= 1 or t >= 24 or (camera.CFrame.Position - home.Position).Magnitude > 0.5 or camera.CameraType.Name ~= "Custom" or left() ~= before or gui.Reveal.Enabled or not seen() or math.abs(lit() - day) > 0.01 then
			bad = bad or string.format("%s %s: %gs, done %d, %d left behind, %s, %s %s", pet.id, tostring(finish), t, done, left() - before, tostring(camera.CFrame.Position), tostring(seen()), tostring(lit()))
		end
	end
	check(string.format("every pet, opened %s (%.1f seconds at most): done once each, the camera back, nothing left behind", how[1], most), bad == nil, bad)
	if k == 1 then
		local slow = 0
		for _, t in long do
			slow = math.max(slow, t)
		end
		check(string.format("left to itself, a Common's in your hands in %.1f seconds and the finest in %.1f", long.Common, slow), long.Common < 9.5 and slow < 12)
	elseif k == 2 then
		check(string.format("...and by somebody who's in a hurry, in %.1f and %.1f", long.Common, long.Secret), long.Common < 3 and long.Secret < 5)
	end
end
Effects.calm = false
check("the whole screen never flashes more than three times in a second", worst <= 3, worst)

-- All of it in the picture, as big as a house: every pet, on a screen that's wide and on one held upright, a
-- moment after it has roared.
do
	local out = {}
	local shapes = { { 1280, 720 }, { 844, 390 }, { 390, 844 } }
	for k, pet in Pets.list do
		for n, size in shapes do
			if n ~= 1 and k % 4 ~= 0 then
				continue
			end
			camera.ViewportSize = Vector2.new(size[1], size[2])
			start(pet, 3, nil)
			Load.clock += 60
			local roared = Load.clock + 30
			for _ = 1, 600 do
				step(1 / 30)
				if Reveal.at() == "out" and part("Kind").Parent.Parent.Visible then
					roared = math.min(roared, Load.clock)
				end
				if Load.clock > roared + (if k % 2 == 0 then 0.3 else 0.6) then
					break
				end
			end
			local model = Workspace:FindFirstChild("Hatching"):FindFirstChild("Pet")
			for _ = 1, 2 do
				for _, w in model:GetDescendants() do
					if w:IsA("Weld") then
						w.Part1.CFrame = w.Part0.CFrame * w.C0 * w.C1:Inverse()
					end
				end
			end
			local tan = math.tan(math.rad(35))
			local high, wide = 0, 0
			for _, d in model:GetDescendants() do
				if d:IsA("BasePart") and d.Transparency < 0.5 and d.Material.Name ~= "Neon" then
					local p = camera.CFrame:PointToObjectSpace(d.CFrame.Position)
					high = math.max(high, p.Y / -p.Z / tan)
					wide = math.max(wide, math.abs(p.X) / -p.Z / tan / (size[1] / size[2]))
				end
			end
			if high > 1 or wide > 1 then
				table.insert(out, string.format("%s %d (%.2f %.2f)", pet.id, size[1], high, wide))
			end
			Reveal.stop(camera)
		end
	end
	camera.ViewportSize = Vector2.new(1280, 720)
	check("every pet's all in the picture when it's as big as a house", #out == 0, table.concat(out, ", "))
end

-- Several, one after another: each a little quicker.
do
	Load.clock += 60
	local was, last, quicker = over, nil, true
	for n = 1, 4 do
		Reveal.start({ nest = n, rarity = "Common", id = "pup", uid = 100 + n, new = false, out = true }, Plot.frame(1))
	end
	local t, since = 0, 0
	local seen_ = over
	while (Reveal.running() or gui.Reveal.Enabled) and t < 60 do
		t += 1 / 30
		since += 1 / 30
		step(1 / 30)
		if over > seen_ then
			quicker = quicker and (last == nil or since <= last + 0.05)
			seen_, last, since = over, since, 0
		end
	end
	for _ = 1, 60 do
		step(1 / 30)
	end
	check(string.format("four in a row, one after another (%.0f seconds left to itself), and none slower than the last", t), over - was == 4 and quicker and t < 27 and left() == before)
end

-- Left in the middle of it, at any moment, by any of them; and another size of screen in the middle of one.
do
	local bad = nil
	for n, id in { "pup", "lynx", "swan", "nova", "jelly" } do
		local pet = Pets.byId[id]
		for k = 1, 11 do
			local was = over
			start(pet, 200 + n * 3 + 1, "Gold")
			for f = 1, k * k * 3 do
				if f == 130 then
					Reveal.skip()
				end
				step(1 / 30)
			end
			Reveal.stop(camera)
			step(1 / 30)
			if over - was ~= 1 or left() ~= before or Reveal.running() or camera.CameraType.Name ~= "Custom" or gui.Reveal.Enabled or not seen() or math.abs(lit() - day) > 0.01 then
				bad = bad or string.format("%s, %d frames in (%d, %d)", id, k * k * 3, over - was, left() - before)
			end
		end
	end
	check("leaving in the middle of it, whenever that is, puts everything back and the pet on its stand", bad == nil, bad)
	local was = over
	start(Pets.byId.lynx, 301, nil)
	for f = 1, 260 do
		if f % 60 == 0 then
			gui.Reveal:Destroy()
			Reveal.mount(gui, if f % 120 == 0 then Vector2.new(844, 390) else Vector2.new(390, 844))
		end
		step(1 / 30)
	end
	run(nil, 1 / 30)
	check("a screen turned round in the middle of it doesn't lose it", over - was == 1 and left() == before)
end

-- Somebody's very first, just snatched back: out on the grass like any other, only quicker, with no card.
do
	local function go(press)
		Load.clock += 60
		local was, card, line = over, false, nil
		camera.CFrame, camera.CameraType = home, Load.roblox.Enum.CameraType.Custom
		Reveal.first({ nest = 1, rarity = "Common", id = "pup", uid = 400, new = true, out = true }, Plot.frame(1))
		local t, cracks = 0, 0
		while Reveal.running() and t < 20 do
			t += 1 / 30
			if press and t > 0.7 and math.floor(t / press) > math.floor((t - 1 / 30) / press) then
				Reveal.skip()
			end
			step(1 / 30)
			local _, _, k = Reveal.at()
			cracks = math.max(cracks, k)
			card = card or part("Card").Visible
			line = if part("Line").Visible then part("Line").Text else line
		end
		local running = t
		for _ = 1, 60 do
			step(1 / 30)
		end
		return running, cracks == 3 and not card and line == "Biscuit Pup is yours!" and over == was + 1 and left() == before and seen() and camera.CameraType.Name == "Custom", string.format("%d cracks, card %s, %s, done %d, %d left", cracks, tostring(card), tostring(line), over - was, left() - before)
	end
	local t, ok, say = go(0.3)
	check(string.format("somebody's first: three presses, one line of words, %.1f seconds", t), ok and t < 4.6, say)
	t, ok, say = go(nil)
	check(string.format("...and by itself in %.1f if they never touch it", t), ok and t < 7.9, say)
end
-- And what everybody else on the island sees of a fine one.
do
	local Afar = Load.module("src/client/Views/Afar")
	local shelf = Instance.new("Folder")
	shelf.Name = "Homes"
	shelf.Parent = Load.dm:GetService("ReplicatedStorage")
	local theirs = Instance.new("Folder")
	theirs.Name = "Home3"
	theirs:SetAttribute("Owner", 77)
	theirs.Parent = shelf
	local eye = (Plot.frame(3) * CFrame.new(20, 6, 120)).Position
	local function watch(seconds, stop)
		local most = 0
		for f = 1, seconds * 30 do
			Load.clock += 1 / 30
			Afar.step(Load.clock, eye)
			Effects.step(camera, 1 / 30)
			most = math.max(most, left() - before)
			if stop and f == stop then
				Afar.clear()
			end
		end
		return most
	end
	Afar.tell(77, "swan", nil, Load.clock)
	local shown = watch(12)
	check("somebody else's Blessed one: a giant over their base, for a moment", shown == 1 and left() == before)
	Afar.tell(77, "pup", "Gold", Load.clock)
	Afar.tell(5, "swan", nil, Load.clock)
	check("...but not for a plain one, or for somebody with no base", watch(12) == 0)
	Afar.tell(77, "dragon", nil, Load.clock)
	watch(9, 180)
	check("...and it's gone at once when you leave", left() == before)
end
Load.done()
