-- What the screen says and shows at each moment, on a computer, a phone and a tablet; and where a
-- character's arms go. lune run tests/screen.luau [folder] also writes each screen for drawing.
local Load = require("./load")
local process = require("@lune/process")
local draw = require("./draw")
local check = Load.check
local Instance, Vector3, CFrame = Load.Instance, Load.Vector3, Load.CFrame
local Vector2 = Load.roblox.Vector2
local Hud = Load.module("src/client/Controllers/Hud")
local Poses = Load.module("src/client/Controllers/Poses")
local dir = process.args[1]

local OBJECTS = {
	{ id = 1, rarity = "Rare", state = "held", holder = "Bot 2", mine = false },
	{ id = 2, rarity = "Common", state = "untouched", mine = false },
	{ id = 3, rarity = "Uncommon", state = "loose", mine = false },
	{ id = 4, rarity = "Common", state = "held", holder = "Bot 5", mine = false },
}
local function objects(mine)
	local list = {}
	for k, o in OBJECTS do
		local c = table.clone(o)
		if k == mine then
			c.state, c.holder, c.mine = "held", "Ava", true
		end
		table.insert(list, c)
	end
	return list
end
local function view(over)
	local v = { phase = "Fight", left = 64.2, playing = true, objects = objects(), shoveIn = 0 }
	for k, x in over do
		v[k] = x
	end
	return v
end

for _, device in { { "desktop", 1280, 720, false }, { "phone", 844, 390, true }, { "tablet", 1080, 810, true } } do
	local name, w, h, touch = device[1], device[2], device[3], device[4]
	local gui = Instance.new("PlayerGui")
	Hud.mount(gui, touch, Vector2.new(w, h))
	local root = gui:FindFirstChild("Fight")
	local function text(path)
		local at = root
		for part in string.gmatch(path, "[^/]+") do
			at = at:FindFirstChild(part)
		end
		return at.Text
	end
	local function show(shot, over)
		Hud.update(view(over))
		if dir then
			draw(gui, { w, h }, dir .. "/" .. name .. "-" .. shot .. ".json")
		end
	end

	show("look", { phase = "Look", left = 5.4 })
	check(name .. ": looking: the clock, what to do, and what's in the room", text("Top/Clock/Time") == "0:06" and text("Top/Line") == "Pick an object to go for" and text("Top/Objects/Object1/Who") == "Bot 2" and text("Top/Objects/Object2/Who") == "Common")
	show("fight", {})
	check(name .. ": empty hands: grab one", text("Top/Clock/Time") == "1:05" and text("Top/Line") == "Grab an object" and not root.Holding.Visible)
	show("near", { near = "Common" })
	check(name .. ": close to one: exactly what to press", text("Top/Line") == (if touch then "Tap Grab" else "Press E to grab it"))
	local all = objects()
	for _, o in all do
		o.state, o.holder = "held", "Bot 1"
	end
	Hud.update(view({ objects = all }))
	check(name .. ": every object taken: go and take one", text("Top/Line") == "Hit a holder to knock it loose")
	show("holding", { objects = objects(3), holding = { rarity = "Uncommon", grip = 60, settled = 0 }, shoveIn = 3.2 })
	check(name .. ": holding: hold on, with your grip on screen", text("Top/Line") == "Hold on until zero" and root.Holding.Visible and math.abs(root.Holding.Bar.Fill.Size.X.Scale - 0.6) < 1e-6 and text("Top/Objects/Object3/Who") == "You")
	if touch then
		check(name .. ": the buttons say what they do with full hands", root.Hit.Text == "Shove 4" and string.find(root.Grab.Text, "drop") ~= nil and root.Hit.Visible)
	else
		check(name .. ": the keys say what they do with full hands", root.Keys.Hint1.Does.Text == "Drop" and root.Keys.Hint2.Does.Text == "Shove 4" and root:FindFirstChild("Hit") == nil)
	end
	show("final", { left = 6.3, objects = objects(1), holding = { rarity = "Rare", grip = 25, settled = 30 } })
	check(name .. ": holding on tightens your grip, and it says so", root.Holding.Grip.Text == "Grip +30%")
	check(name .. ": the last ten seconds count down, large", root.Final.Visible and root.Final.Text == "7")
	local wins = { { rarity = "Rare", name = "Ava", mine = true }, { rarity = "Uncommon", name = "Bot 2", mine = false }, { rarity = "Common", name = "Bot 4", mine = false }, { rarity = "Common", mine = false } }
	show("won", { phase = "Results", left = 5, objects = {}, results = wins })
	check(name .. ": you won, and what everyone else got", root.Results.Visible and root.Results.Title.Text == "You won a Rare" and root.Results.Win1.Who.Text == "You" and root.Results.Win4.Who.Text == "Nobody" and not root.Final.Visible)
	Hud.update(view({ phase = "Results", results = { { rarity = "Epic", name = "Ava", mine = true } } }))
	check(name .. ": (and its grammar)", root.Results.Title.Text == "You won an Epic")
	Hud.update(view({ phase = "Results", results = { { rarity = "Rare", name = "Bot 1", mine = false } } }))
	check(name .. ": you didn't: said plainly", root.Results.Title.Text == "Nothing this time")
	show("watching", { playing = false, left = 41 })
	check(name .. ": watching: told you're in the next one, with no buttons that do nothing", text("Top/Line") == "You're in the next round" and not root.Results.Visible and (if touch then not root.Grab.Visible else not root.Keys.Visible))
	Hud.hurt()
	check(name .. ": a hit on you flashes the edges", root.Flash.BackgroundTransparency < 0.8)
	for _ = 1, 10 do
		Hud.update(view({}))
	end
	check(name .. ": ...and it fades", root.Flash.BackgroundTransparency >= 1)

	-- Nothing too small to read, and buttons big enough for a thumb.
	local least, thumb = math.huge, true
	for _, d in root:GetDescendants() do
		if d:IsA("TextLabel") or d:IsA("TextButton") then
			least = math.min(least, d.TextSize)
		end
		if d:IsA("TextButton") then
			thumb = thumb and d.Size.X.Offset >= 48 and d.Size.Y.Offset >= 48
		end
	end
	check(name .. ": no text under 11, buttons at least 48 across", least >= 11 and thumb, least)
	Hud.unmount()
end

---------------------------------------------------------------------------------------------------
-- Arms. Built the way the server builds a computer player, posed the way a client poses it.
---------------------------------------------------------------------------------------------------
do
	local Bodies = Load.module("src/server/Services/Bodies")
	local bot = Bodies.bot("bot1", "Bot 1", Load.dm:GetService("Workspace"))
	for _, j in bot.model:GetDescendants() do
		if j:IsA("Motor6D") then
			j.Transform = CFrame.new()
		elseif j:IsA("BasePart") then
			j.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
		end
	end
	local function hand(part, joint)
		local j = bot.model.Torso:FindFirstChild(joint)
		local at = bot.model.Torso.CFrame * j.C0 * j.Transform * j.C1:Inverse()
		return at, at * Vector3.new(0, -1, 0), bot.model:FindFirstChild(part)
	end
	local built = true
	for part, joint in { ["Right Arm"] = "Right Shoulder", ["Left Arm"] = "Left Shoulder", ["Right Leg"] = "Right Hip", ["Left Leg"] = "Left Hip", ["Head"] = "Neck" } do
		local at, _, p = hand(part, joint)
		built = built and (at.Position - p.CFrame.Position).Magnitude < 0.01
	end
	check("a computer player's joints hold every part where it was built", built)
	local torso = bot.model.Torso.CFrame.Position
	bot.model:SetAttribute("Holding", 1)
	for _ = 1, 20 do
		Poses.step(bot.model, 0.05)
	end
	local _, right = hand("Right Arm", "Right Shoulder")
	local _, left = hand("Left Arm", "Left Shoulder")
	check("holding something: both hands up over the head", right.Y > torso.Y + 1.8 and left.Y > torso.Y + 1.8, right.Y .. " " .. left.Y)
	bot.model:SetAttribute("Holding", nil)
	for _ = 1, 20 do
		Poses.step(bot.model, 0.05)
	end
	_, right = hand("Right Arm", "Right Shoulder")
	check("put down: arms at their sides", right.Y < torso.Y)
	Poses.swing("bot1", "hit")
	local forward, back = 0, 0
	for _ = 1, 14 do
		Load.clock += 0.02
		Poses.step(bot.model, 0.02)
		local _, h = hand("Right Arm", "Right Shoulder")
		-- (Forwards is -Z.)
		forward, back = math.max(forward, torso.Z - h.Z), math.min(back, torso.Z - h.Z)
	end
	check("a hit swings the arm back, then well forward", forward > 1.2 and back < -0.3, forward .. " " .. back)
end

Load.done()
