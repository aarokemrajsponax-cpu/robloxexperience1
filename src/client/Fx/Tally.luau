--!strict
-- How much this player's done to somebody. The first hit's a number; the next one in time isn't another number on
-- top of it but the same one, bigger: it adds up for as long as they keep at it, and goes from white to yellow to
-- orange to magenta on the way. What it says is what the server said was done, and nothing else.
--
-- A handful of them, made once and used over and over.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Effects = require(script.Parent.Effects)
local Look = require(script.Parent.Parent.UI.Look)

local Tally = {}

Tally.few = false -- (a phone)
local MOST = { 6, 4 }
local KEEPS = 2.4 -- seconds between one hit and the next for it still to be the same go at them
local STAYS, GOES = 0.75, 0.25 -- and how long it's there to be read
-- (Health's a hundred: the last of these is somebody nearly done for.)
type Step = { from: number, colour: Color3, size: number }
local STEPS: { Step } = {
	{ from = 75, colour = Color3.fromRGB(255, 62, 190), size = 74 },
	{ from = 45, colour = Palette.Orange, size = 60 },
	{ from = 20, colour = Palette.Yellow, size = 48 },
	{ from = 0, colour = Palette.White, size = 36 },
}
Tally.STEPS = STEPS

type Count = { part: BasePart, text: TextLabel, edge: UIStroke, scale: UIScale, who: string, total: number, hits: number, since: number, lean: number, size: number }
local counts: { Count } = {}
local folder: Folder? = nil
Tally.peek = function(): { Count }
	return counts
end

local function home(): Folder
	local f = folder
	if f and f.Parent then
		return f
	end
	local new = Instance.new("Folder")
	new.Name = "Tally"
	new.Parent = Workspace
	folder = new
	return new
end
local function make(): Count
	local p = Kit.block(home(), "Count", Vector3.new(0.2, 0.2, 0.2), CFrame.identity, Palette.White, { fade = 1, shadow = false })
	local gui = Instance.new("BillboardGui")
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Size = UDim2.fromOffset(260, 130)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = 130
	gui.Enabled = false
	gui.Parent = p
	local t = Look.text(gui, "Text", 48, true, Palette.White)
	t.Size = UDim2.fromScale(1, 1)
	local edge = Look.outline(t, 4)
	local scale = Instance.new("UIScale")
	scale.Parent = t
	return { part = p, text = t, edge = edge, scale = scale, who = "", total = 0, hits = 0, since = math.huge, lean = 0, size = 1 }
end

-- `much` more, done to `who`, who's `at`.
function Tally.add(who: string, much: number, at: Vector3)
	local c: Count? = nil
	for _, x in counts do
		if x.who == who and x.since < KEEPS then
			c = x
		end
	end
	if not c then
		-- (One that's nobody's; or a new one; or whichever's been up longest.)
		for _, x in counts do
			if x.since == math.huge then
				c = x
			end
		end
		if not c and #counts < MOST[if Tally.few then 2 else 1] then
			local new = make()
			table.insert(counts, new)
			c = new
		elseif not c then
			for _, x in counts do
				if not c or x.since > c.since then
					c = x
				end
			end
		end
		if c then
			c.who, c.total, c.hits = who, 0, 0
		end
	end
	if not c then
		return
	end
	c.total += much
	c.hits += 1
	c.since = 0
	c.lean = (if c.hits % 2 == 0 then 1 else -1) * math.random(5, 11)
	c.part.CFrame = CFrame.new(at)
	c.text.Text = tostring(math.floor(c.total + 0.5))
	for _, s in STEPS do
		if c.total >= s.from then
			c.text.TextColor3, c.size = s.colour, s.size / 48
			break
		end
	end
	c.text.TextTransparency, c.edge.Transparency = 0, 0
	local gui = c.part:FindFirstChildOfClass("BillboardGui")
	if gui then
		gui.Enabled = true
	end
	Tally.step(0)
end

function Tally.step(dt: number)
	for _, c in counts do
		if c.since == math.huge then
			continue
		end
		local before = c.since
		c.since += dt
		local t = c.since
		if before >= STAYS + GOES then
			if t >= KEEPS then
				c.since = math.huge
			end
			continue
		end
		-- (Slammed down from twice the size, a bit crooked; straight; and then up and away.)
		local slam = math.clamp(t / 0.11, 0, 1)
		local calm = if Effects.calm then 0.25 else 1
		c.scale.Scale = c.size * (1 + 0.9 * calm * (1 - slam) ^ 2 + 0.12 * calm * math.sin(slam * math.pi))
		c.text.Rotation = c.lean * calm * (1 - math.clamp(t / 0.3, 0, 1))
		local gone = math.clamp((t - STAYS) / GOES, 0, 1)
		c.text.Position = UDim2.fromOffset(0, -10 * math.min(1, t * 3) - 26 * gone)
		if gone > 0 then
			c.text.TextTransparency, c.edge.Transparency = gone, gone
		end
		if gone >= 1 then
			local gui = c.part:FindFirstChildOfClass("BillboardGui")
			if gui then
				gui.Enabled = false
			end
		end
	end
end

-- (They're home, or somewhere else altogether.)
function Tally.clear()
	table.clear(counts)
	if folder then
		folder:Destroy()
		folder = nil
	end
end

return Tally
