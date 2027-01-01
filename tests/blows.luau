-- How the fighting's drawn: every weapon, every ability, and the moments that matter. Each makes its show and leaves
-- nothing behind it; this player's own come first and there's only so much for the rest; nothing's made while it's
-- going on; the whole screen changes three times a second at the very most; and calm is calm.
-- lune run tests/blows.luau
local Load = require("./load")
local check, Vector3, CFrame = Load.check, Load.Vector3, Load.CFrame
local Workspace = Load.dm:GetService("Workspace")
local Config = Load.module("src/shared/Config")
local Effects = Load.module("src/client/Fx/Effects")
local Ink = Load.module("src/client/Fx/Ink")
local Marks = Load.module("src/client/Fx/Marks")
local Blows = Load.module("src/client/Fx/Blows")
local Casts = Load.module("src/client/Fx/Casts")
local Slashes = Load.module("src/client/Fx/Slashes")
local Tally = Load.module("src/client/Fx/Tally")
local Look = Load.module("src/client/UI/Look")
local Kit = Load.module("src/shared/Kit")

local V = Vector3.new
local HERE, AWAY = V(0, 3, 0), V(0, 0, 1)
local camera = Workspace.CurrentCamera
camera.CFrame = CFrame.lookAt(V(-5, 10, -14), V(0, 3, 4))
local screen = Load.roblox.Instance.new("Folder")
Look.scale = 1
Slashes.mount(screen, Load.roblox.Vector2.new(1280, 720))
local root = Kit.block(Workspace, "Root", V(2, 2, 1), CFrame.new(HERE), Load.roblox.Color3.new(1, 1, 1), nil)

local function step(seconds)
	local t = 0
	while t < seconds - 1e-6 do
		Load.clock += 1 / 60
		Effects.step(nil, 1 / 60)
		Ink.step(1 / 60)
		Blows.step()
		Slashes.step(1 / 60)
		Tally.step(1 / 60)
		t += 1 / 60
	end
end
local function strokes()
	local n = 0
	for _, d in Workspace.Ink:GetDescendants() do
		if d:IsA("Beam") and d.Enabled then
			n += 1
		end
	end
	return n
end
local function pieces()
	local n = 0
	for _, d in Workspace.Ink:GetChildren() do
		if d.Name ~= "Board" and d.Transparency < 0.99 then
			n += 1
		end
	end
	return n
end
-- Nothing going on, nothing showing, and everything that was borrowed handed back.
local function quiet()
	local p = Ink.peek()
	local back = true
	for what in Ink.MOST do
		back = back and #p.free[what] == p.made[what]
	end
	return #p.live == 0 and strokes() == 0 and pieces() == 0 and back
end
local function reset()
	Ink.clear()
	step(1.2)
end

-- Made ahead of time, a little a frame
for _ = 1, 200 do
	Ink.ready()
end
local p = Ink.peek()
local whole = true
for what, much in Ink.MOST do
	whole = whole and p.made[what] == much[1]
end
check("what it's drawn with is all made ahead of time", whole)
check("...and none of it shows", quiet())
local function count()
	return #Workspace.Ink:GetDescendants()
end
local all = count()

-- Every weapon
local dull, left, tiny, seen = {}, {}, {}, {}
for kind in Config.Weapons do
	if not Blows.LOOKS[kind] or not Blows.ARCS[kind] then
		table.insert(dull, kind .. " has no look of its own")
		continue
	end
	local level = Blows.hit(kind, HERE, AWAY, true, false)
	step(0.08)
	local light = strokes() + pieces()
	if level ~= 3 or light < 20 then
		table.insert(dull, kind .. " " .. light)
	end
	step(1.4)
	if not quiet() then
		table.insert(left, kind)
	end
	Blows.hit(kind, HERE, AWAY, true, true)
	step(0.08)
	if strokes() + pieces() <= light and not ({ Pan = true, Slap = true, Storm = true, Anchor = true })[kind] then
		table.insert(tiny, string.format("%s %d, and then %d", kind, light, strokes() + pieces()))
	end
	reset()
	Blows.swing(kind, root, true)
	step(Config.Weapons[kind].lands)
	if strokes() < 4 then
		table.insert(dull, kind .. "'s swing " .. strokes())
	end
	step(1)
	if not quiet() then
		table.insert(left, kind .. "'s swing")
	end
	local look = Blows.LOOKS[kind]
	local key = look.main:ToHex() .. look.deep:ToHex()
	if seen[key] then
		table.insert(dull, kind .. " looks like " .. seen[key])
	end
	seen[key] = kind
end
check("every weapon has a hit and a swing, and its own two colours", #dull == 0, table.concat(dull, "; "))
check("...and they leave nothing behind", #left == 0, table.concat(left, ", "))
check("the third in a row is a bigger one", #tiny == 0, table.concat(tiny, "; "))

-- Every ability
dull, left, seen = {}, {}, {}
for kind in Config.Abilities do
	local level = if Casts.SIGNS[kind] and Casts.COLOURS[kind] then Casts.cast(kind, HERE, AWAY, true, root) else 0
	step(0.15)
	if level ~= 3 or strokes() < 30 then
		table.insert(dull, kind .. " " .. strokes())
	end
	step(1.8)
	if not quiet() then
		table.insert(left, kind)
	end
	local key = if Casts.COLOURS[kind] then Casts.COLOURS[kind][1]:ToHex() else "none"
	if seen[key] then
		table.insert(dull, kind .. " is the colour of " .. seen[key])
	end
	seen[key] = kind
	if Casts.COLOURS[kind] then
		Casts.met(kind, HERE, V(0, 3, -12), false, true)
		step(0.15)
		if strokes() < 20 then
			table.insert(dull, kind .. " on you " .. strokes())
		end
		step(1.6)
		if not quiet() then
			table.insert(left, kind .. " on you")
		end
	end
end
check("every ability has a show, a sign and a colour that's nobody else's", #dull == 0, table.concat(dull, "; "))
check("...and they leave nothing behind", #left == 0, table.concat(left, ", "))

-- The moments that matter. (How big one is: how much of it there is, for how long. So many strokes, for a second.)
local GOLD = Load.roblox.Color3.fromRGB(255, 196, 40)
local function moment(name, does, least)
	does()
	step(0.1)
	local n = strokes()
	local much = 0
	for _ = 1, 28 do
		much += strokes() * 0.1
		step(0.1)
	end
	check(name .. " is a show, and then it's gone", n >= (least or 20) and quiet(), n)
	return much
end
local light = moment("a light hit", function()
	Blows.hit("Bat", HERE, AWAY, true, false)
end)
local loose = moment("a cocoon knocked loose", function()
	Blows.loose(HERE, GOLD, true, true)
end)
local steal = moment("a steal", function()
	Blows.steal(HERE, V(0, 3, 6), GOLD, true, false)
end)
local robbed = moment("being stolen from", function()
	Blows.steal(HERE, V(0, 3, 6), GOLD, false, true)
end)
local out = moment("a knock-out", function()
	Blows.out(HERE, AWAY, true, false, 1)
end)
moment("a comet coming down", function()
	Casts.crash(V(0, 0, 0), 9, true)
end)
moment("two of them changing places", function()
	Casts.swapped(HERE, V(20, 3, 0), true)
end)
moment("a pull", function()
	Casts.pulled(V(20, 3, 0), HERE, true)
end, 8)
moment("stars round somebody's head", function()
	Blows.dizzy(function()
		return HERE
	end, 2, true)
end)
-- Vespera's, as they land
local Gales = Load.module("src/client/Fx/Gales")
for name, with in { slash = { 11 }, gale = { AWAY, 38, 40 }, thorns = { AWAY, 45, 46 }, dive = { AWAY, 44, 9 }, wave = {}, returned = { true } } do
	moment("her " .. name, function()
		Gales[name](HERE, table.unpack(with))
	end, 16)
end
for k = 1, 30 do
	Gales.storm(V(k, 0, 0), 6)
	Gales.petal(V(0, 0, k), 5)
end
step(0.05)
check("however many of her lights come down at once, only so many are drawn", #Ink.peek().live <= 7, #Ink.peek().live)
step(1)
check("...and they go", quiet())
check("nothing's bigger than a steal, for both of them", steal > out and steal > loose and robbed > out and out > light * 1.5, string.format("steal %.0f, robbed %.0f, out %.0f, loose %.0f, light %.0f", steal, robbed, out, loose, light))
for _, what in { "Shield", "Decoy", "Helper", "Guard", "Trap", "Freeze" } do
	Casts.over(what, HERE)
end
step(1)
check("and when something's over, nothing's left", quiet())

-- Made once: none of that made anything
check("nothing was made for any of it", count() == all, count() - all)

-- Whose comes first
reset()
local function how(far, close)
	Blows.hit("Pan", HERE + V(0, 0, far), AWAY, close, false)
	step(0.06)
	local n, wide = strokes() + pieces(), 0
	for _, s in Ink.peek().live do
		wide = math.max(wide, s.rank)
	end
	reset()
	return n, wide
end
local mine, near, far, gone = how(0, true), how(15, false), how(70, false), how(160, false)
check("somebody else's is less than yours, one across the arena's a spark, and beyond that there's nothing", mine > near and near > far * 2 and far > 0 and far <= 14 and gone == 0, string.format("%d, %d, %d, %d", mine, near, far, gone))
-- (Twelve of them, all at it, near and far: and still this player's own has everything it needs.)
local busy, short = 0, 0
for round = 1, 30 do
	for k = 1, 12 do
		Blows.hit("Storm", V(math.sin(k) * 30, 3, math.cos(k) * 30), AWAY, false, true)
		Blows.swing("Storm", root, false)
	end
	if round % 5 == 0 then
		Blows.hit("Bat", HERE, AWAY, true, true)
		local own = Ink.peek().live[#Ink.peek().live]
		local n = 0
		for _, g in own.groups do
			n += g.used
		end
		if own.rank ~= 3 or n < 40 then
			short += 1
		end
	end
	step(0.1)
	busy = math.max(busy, #Ink.peek().live)
end
check("twelve fighting is never more than so many at once", busy <= 16, busy)
check("...and yours is always whole", short == 0, short)
check("...and nothing's made for it", count() == all, count() - all)
reset()
check("...and it all goes", quiet())
-- A phone has a little over half
Ink.away()
Ink.few = true
for _ = 1, 200 do
	Ink.ready()
end
check("a phone has a good deal less to draw with", count() < all * 0.68 and count() > 0, count() .. " of " .. all)
local weak = {}
for kind in Config.Abilities do
	if Casts.cast(kind, HERE, AWAY, true, root) ~= 3 then
		table.insert(weak, kind)
	end
	step(0.1)
end
Blows.steal(HERE, V(0, 3, 6), GOLD, true, false)
step(0.1)
check("...and it's still enough for everything of your own, one on another", #weak == 0 and strokes() > 60, table.concat(weak, ", ") .. " " .. strokes() .. " with " .. #Ink.peek().free.Board .. " to spare")
Ink.away()
check("at home there's none of it", Workspace:FindFirstChild("Ink") == nil)
Ink.few = false

-- The whole screen, three times a second at the most
step(2)
local function flashes(does)
	local n, was = 0, Effects.may
	Effects.may = function()
		local yes = was()
		n += if yes then 1 else 0
		return yes
	end
	local worst = {}
	for _ = 1, 240 do
		does()
		local before = n
		n = 0
		step(1 / 60)
		table.insert(worst, before)
	end
	Effects.may = was
	local most = 0
	for k = 1, #worst - 59 do
		local sum = 0
		for i = k, k + 59 do
			sum += worst[i]
		end
		most = math.max(most, sum)
	end
	return most
end
local most = flashes(function()
	Effects.impact(GOLD)
	Effects.flare()
	Blows.out(HERE, AWAY, true, false, 3)
	Blows.steal(HERE, V(0, 3, 6), GOLD, true, false)
end)
check("however much is going on, the screen flashes three times a second at the most", most <= 3 and most > 0, most)
step(3)
Blows.steal(HERE, V(0, 3, 6), GOLD, true, false)
step(0.06)
local gui = screen:FindFirstChild("Slashes")
local function across()
	local n = 0
	for _, d in gui:GetDescendants() do
		if d:IsA("Frame") and string.sub(d.Name, 1, 3) == "Cut" and d.Visible then
			n += 1
		end
	end
	return n
end
check("a steal cuts right across the screen", gui.Enabled and across() >= 3, across())
step(1)
check("...for well under a second", not gui.Enabled and across() == 0)

-- Calm is calm
reset()
Effects.calm = true
Blows.steal(HERE, V(0, 3, 6), GOLD, true, false)
step(0.06)
local calm = strokes()
Effects.calm = false
Ink.clear()
Blows.steal(HERE, V(0, 3, 6), GOLD, true, false)
step(0.06)
local usual = strokes()
Ink.clear()
Slashes.clear()
Effects.calm = true
Blows.steal(HERE, V(0, 3, 6), GOLD, true, false)
step(0.06)
check("with the calm setting there's nothing across the screen", not gui.Enabled)
check("...nothing hangs", Ink.peek().live[1].held == 0)
check("...and there's less of it, but it's still there", calm < usual and calm > 20, calm .. " of " .. usual)
step(3)
check("...and then it's gone", quiet())
Effects.calm = false

-- Adding up
Tally.clear()
Tally.add("bob", 12, HERE)
local c = Tally.peek()[1]
local first = c.size
check("a hit's a number: what it was, and no more", c.text.Text == "12" and #Tally.peek() == 1, c.text.Text)
step(0.5)
Tally.add("bob", 12, HERE)
step(0.9)
Tally.add("bob", 24, HERE)
check("keep at it, and it adds up", c.text.Text == "48" and #Tally.peek() == 1, c.text.Text)
check("...bigger, and another colour", c.size > first and c.text.TextColor3 ~= Tally.STEPS[#Tally.STEPS].colour, c.size)
Tally.add("cat", 10, HERE)
check("somebody else has their own", #Tally.peek() == 2 and Tally.peek()[2].text.Text == "10")
step(3)
Tally.add("bob", 12, HERE)
check("leave off for a while, and it starts again", #Tally.peek() == 2 and (Tally.peek()[1].text.Text == "12" or Tally.peek()[2].text.Text == "12") and not (Tally.peek()[1].text.Text == "60"))
for k = 1, 20 do
	Tally.add("n" .. k, 5, HERE)
end
check("there's never more than a handful", #Tally.peek() <= 6, #Tally.peek())
step(4)
local up = 0
for _, x in Tally.peek() do
	up += if x.part:FindFirstChildOfClass("BillboardGui").Enabled then 1 else 0
end
check("...and none of them stays", up == 0, up)
Tally.clear()
check("...or comes home", Workspace:FindFirstChild("Tally") == nil)
Blows.shade(root.Parent)
step(0.3)
check("whoever's a black shape for an instant is themselves again", Workspace:FindFirstChild("Shade") == nil)
Blows.clear()
check("and when it's over, it's over", Workspace:FindFirstChild("Ink") == nil and Workspace:FindFirstChild("Shade") == nil)

Load.done()
