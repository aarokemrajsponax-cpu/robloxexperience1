--!strict
-- The view goes dark for a blink and comes back: over a cut of the camera, or when the game puts
-- your character down somewhere else. It covers the world and nothing on the screen.

local Look = require(script.Parent.Look)

local Blink = {}

local gui: ScreenGui? = nil
local sheet: Frame? = nil
local left, long, deep = 0, 1, 0

function Blink.mount(parent: Instance)
	local g = Instance.new("ScreenGui")
	g.Name = "Blink"
	g.ResetOnSpawn = false
	g.IgnoreGuiInset = true
	g.DisplayOrder = -5
	g.Enabled = false
	g.Parent = parent
	gui = g
	sheet = Look.box(g, "Dark", UDim2.fromScale(1, 1), nil, Look.INK, 0)
end

function Blink.go(time: number?, strength: number?)
	long = time or 0.32
	left, deep = long, strength or 0.96
end

function Blink.step(dt: number)
	local g, s = gui, sheet
	if not g or not s then
		return
	end
	g.Enabled = left > 0
	if left > 0 then
		-- (Dark for the first moment, while things settle where they are; then it clears.)
		local x = math.clamp(left / long / 0.8, 0, 1)
		s.BackgroundTransparency = 1 - deep * x * x * (3 - 2 * x)
		left -= dt
	end
end

return Blink
