-- The words along the top while Roblox's own menu is open. lune run tests/goodbye.luau [folder] also
-- writes them for drawing, on strips the size of a phone's, a tablet's and a computer's.
local process = require("@lune/process")
local Load = require("./load")
local Draw = require("./draw")
local check, Instance, Vector2 = Load.check, Load.roblox.Instance, Load.roblox.Vector2
local service = { MenuIsOpen = false }
Load.services.GuiService = service
local Goodbye = Load.module("src/client/UI/Goodbye")
local Look = Load.module("src/client/UI/Look")
local gui = Instance.new("PlayerGui")
Goodbye.mount(gui)
local g = gui.Goodbye
Goodbye.step(0)
check("nothing's said while they play", not g.Enabled)
service.MenuIsOpen = true
local small = {}
for _, strip in { { "phone", 660, 48 }, { "narrow", 250, 48 }, { "notch", 470, 48 }, { "tablet", 900, 48 }, { "computer", 1150, 48 }, { "big", 1700, 58 } } do
	g.AbsoluteSize = Vector2.new(strip[2], strip[3])
	Goodbye.step(1)
	local words, size = g.Words.Text, g.Words.TextSize
	local widest, lines = 0, 0
	for line in string.gmatch(words, "[^\n]+") do
		widest, lines = math.max(widest, Look.wide(line, size, true)), lines + 1
	end
	local same = string.gsub(words, "\n", " ") == "YOU EARN MONEY FROM PETS OFFLINE"
	if not (g.Enabled and same and widest <= strip[2] and lines * size <= strip[3] * 1.13 and size >= (if strip[2] < 300 then 18 else 24)) then
		table.insert(small, string.format("%s: %d high, %d of %d wide", strip[1], size, widest, strip[2]))
	end
	print(strip[1], size, lines)
end
check("the menu opens: big words that fit whatever's free along the top", #small == 0, table.concat(small, "; "))
local before = g.Words.UIGradient.Color.Keypoints[1].Value
Goodbye.step(2.5)
check("the colours move along", g.Words.UIGradient.Color.Keypoints[1].Value ~= before)
before = g.Words.UIGradient.Color.Keypoints[1].Value
Goodbye.calm = true
Goodbye.step(4)
check("...but not for anybody who's asked for calm", g.Words.UIGradient.Color.Keypoints[1].Value == before)
if process.args[1] then
	-- (What Roblox's own buttons leave of a phone's top strip.)
	g.AbsoluteSize = Vector2.new(660, 58)
	Goodbye.calm = false
	Goodbye.step(5)
	g.IgnoreGuiInset = true
	g.Words.Position, g.Words.Size = Load.roblox.UDim2.fromOffset(172, 0), Load.roblox.UDim2.fromOffset(660, 58)
	Draw.screen(gui, { 844, 390 }, process.args[1] .. "/goodbye.json")
end
service.MenuIsOpen = false
Goodbye.step(5)
check("and gone when it's shut", not g.Enabled)
Load.done()
