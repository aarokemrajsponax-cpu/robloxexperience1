--!strict
-- What a new player's first few minutes are for, standing in the middle of their own hall from the moment
-- they walk in: the cocoon Orin's keeping for them, turning in its own light on a small stand, with five
-- lamps round the foot of it. A lamp comes on for every star they get. (And then, one star short, somebody
-- comes through the roof for it: Controllers/Practice.)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local First = require(ReplicatedStorage.Shared.First)
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Plot = require(ReplicatedStorage.Shared.Plot)
local Look = require(script.Parent.Parent.UI.Look)
local Spare = require(script.Parent.Parent.Spare)
local CocoonView = require(script.Parent.CocoonView)
local Rays = require(script.Parent.Rays)

local PrizeView = {}

local V = Vector3.new
-- Where it stands, on the floor of the base; and how high over that the cocoon's middle is.
PrizeView.SPOT = V(0, Plot.FLOOR, -43)
PrizeView.HIGH = 5.6

type Stand = {
	folder: Folder,
	frame: CFrame,
	egg: CocoonView.View,
	rays: Rays.Rays,
	lamps: { { part: BasePart, light: PointLight } },
	sign: BillboardGui,
	words: TextLabel,
	lit: number,
	age: number, -- since the last of them came on
	held: boolean, -- the cocoon's in somebody else's hands
}
local stand: Stand? = nil

local function made(frame: CFrame): Stand
	local folder = Instance.new("Folder")
	folder.Name = "Prize"
	local at = frame * CFrame.new(PrizeView.SPOT)
	local rarity = Config.Economy.firstPrize
	local glow = Palette.Rarity[rarity].glow
	local quiet: Kit.Look = { shadow = false }
	Kit.cylinder(folder, "Step", 8.4, 0.5, at * CFrame.new(0, 0.25, 0), Palette.Slate, quiet)
	Kit.cylinder(folder, "Rim", 7.4, 0.3, at * CFrame.new(0, 0.65, 0), Palette.Gold, quiet)
	Kit.cylinder(folder, "Foot", 6.4, 0.9, at * CFrame.new(0, 0.95, 0), Palette.White, quiet)
	Kit.cylinder(folder, "Dish", 4.6, 0.5, at * CFrame.new(0, 1.65, 0), Palette.Gold, quiet)
	Kit.cylinder(folder, "Glow", 3.9, 0.52, at * CFrame.new(0, 1.68, 0), glow, { shadow = false, material = Enum.Material.Neon })
	-- (All five where they can be seen from the door.)
	local lamps: { { part: BasePart, light: PointLight } } = {}
	for k = 1, First.STARS do
		local turn = math.rad((k - (First.STARS + 1) / 2) * 27)
		local part = Kit.ball(folder, "Lamp" .. k, 0.95, at * CFrame.Angles(0, turn, 0) * CFrame.new(0, 0.75, 3.75), Palette.SlateLight, quiet)
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Enabled = Palette.Yellow, 7, 1.4, false
		light.Parent = part
		lamps[k] = { part = part, light = light }
	end
	for _, p in folder:GetDescendants() do
		if p:IsA("BasePart") then
			p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		end
	end
	local egg = CocoonView.make(rarity, folder)
	local sign = Instance.new("BillboardGui")
	sign.Name = "Sign"
	sign.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	sign.Size = UDim2.new(10, 40, 2, 10)
	sign.LightInfluence = 0
	sign.MaxDistance = 90
	sign.StudsOffsetWorldSpace = V(0, 4.7, 0)
	sign.Adornee = egg.rig.root
	sign.Parent = folder
	local pill = Look.box(sign, "Pill", UDim2.fromScale(1, 1), nil, Look.INK, 0.08)
	Look.round(pill, -1)
	Look.edge(pill, Palette.Yellow, 3)
	local words = Look.text(pill, "Words", 30, true, Look.WHITE)
	words.Size, words.Position = UDim2.fromScale(0.86, 0.72), UDim2.fromScale(0.07, 0.14)
	words.TextScaled = true
	local new: Stand = {
		folder = folder, frame = frame, egg = egg, rays = Rays.make(folder, glow),
		lamps = lamps, sign = sign, words = words, lit = -1, age = 9, held = false,
	}
	folder.Parent = Workspace
	return new
end

local function light(s: Stand, stars: number)
	if s.lit == stars then
		return
	end
	s.age = if s.lit >= 0 and stars > s.lit then 0 else 9
	s.lit = stars
	for k, lamp in s.lamps do
		local on = k <= stars
		lamp.part.Color = if on then Palette.Yellow else Palette.SlateLight
		lamp.part.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
		lamp.light.Enabled = on
	end
	local left = First.STARS - stars
	s.words.Text = if left == 1 then "1 more star!" elseif left <= 0 then "It's yours!" else left .. " stars and it's yours!"
end

-- Where the cocoon is, out on the floor of the island.
function PrizeView.at(frame: CFrame, now: number): CFrame
	return frame * CFrame.new(PrizeView.SPOT + V(0, PrizeView.HIGH + math.sin(now * 1.8) * 0.25, 0)) * CFrame.Angles(0, now * 0.9, 0)
end

-- Every frame at home. `on`: it's there. `held`: the stand is, but the cocoon's somebody else's to draw.
function PrizeView.step(now: number, dt: number, frame: CFrame, stars: number, on: boolean, held: boolean, eye: Vector3?)
	local s = stand
	if not on then
		if s then
			stand = nil
			s.folder:Destroy()
		end
		return
	end
	if not s or s.frame ~= frame then
		local new = Spare.make("The prize", function()
			return made(frame)
		end)
		if not new then
			return
		elseif s then
			s.folder:Destroy()
		end
		s = new
		stand = new
	end
	local it = s :: Stand
	light(it, stars)
	it.age += dt
	-- (The one that's just come on swells.)
	for k, lamp in it.lamps do
		local size = if k == it.lit and it.age < 0.6 then 0.95 + math.sin(it.age / 0.6 * math.pi) * 1.1 else 0.95
		if lamp.part.Size.X ~= size then
			lamp.part.Size = V(size, size, size)
		end
	end
	if it.held ~= held then
		it.held = held
		it.sign.Enabled = not held
		it.egg.built.model.Parent = if held then nil else it.folder
	end
	local at = PrizeView.at(frame, now)
	if not held then
		CocoonView.pose(it.egg, at, now, 1.35)
	end
	local p = at.Position
	local out = if eye and (p - eye).Magnitude > 0.5 then (p - eye).Unit else V(0, 0, -1)
	Rays.pose(it.rays, CFrame.lookAt(p + out * 2, p - out * 10), if held then 0 else 7.5, now * 0.35, 0.35)
end

-- (For tests.) How many lamps are lit; nil: it isn't there.
function PrizeView.peek(): number?
	return if stand then stand.lit else nil
end

return PrizeView
