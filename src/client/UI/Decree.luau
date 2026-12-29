--!strict
-- What the owner says: their face in a gold ring with their crown on it, their name, and their words written
-- out large. It takes its turn with the other notices (Herald), and the owner's panel shows one before it's
-- sent (OwnerPanel).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Crown = require(ReplicatedStorage.Shared.Models.Crown)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Look = require(script.Parent.Look)

local Decree = {}

export type Said = { who: number, name: string, text: string }
-- `step(age)`: how it stands so many seconds after it came up.
export type Card = { frame: Frame, scale: UIScale, high: number, takes: number, step: (age: number) -> () }

local PALE, DEEP = Color3.fromRGB(255, 240, 178), Color3.fromRGB(226, 142, 26)
local FAST = 34 -- letters a second
local LANDS = 0.42 -- the crown's on by then

local function gold(o: Instance): UIGradient
	return Look.shade(o, PALE, DEEP)
end
-- The size words can be, up to `big`, to stand in so many rows.
local function fits(text: string, big: number, least: number, room: number, rows: number): (number, number)
	local n = rows
	for size = big, least, -1 do
		local line = math.floor(size * 1.1 + 0.5)
		n = math.floor(Look.tall(text, line, true, room) / line + 0.5)
		if n <= rows then
			return size, n
		end
	end
	return least, n -- (and as many as it takes, if it's that long)
end

-- `wide`: how much room there is. `small`: on a phone. (It hangs from the middle of its top edge.)
function Decree.make(parent: Instance, said: Said, wide: number, small: boolean): Card
	local side = if small then 74 else 124 -- the face
	local left = side + (if small then 20 else 40)
	local room = wide - left - (if small then 14 else 30)
	local size, rows = fits(said.text, if small then 21 else 38, if small then 12 else 18, room - 4, 3)
	local line = math.floor(size * 1.1 + 0.5)
	local head = if small then 26 else 44
	local high = math.max(side + (if small then 12 else 24), head + rows * line + (if small then 20 else 38))
	local f = Look.box(parent, "Decree", UDim2.fromOffset(wide, high), nil, Look.WHITE)
	f.AnchorPoint = Vector2.new(0.5, 0)
	local corner = if small then 16 else 24
	Look.round(f, corner)
	Look.shade(f, Color3.fromRGB(62, 34, 104), Color3.fromRGB(22, 12, 44))
	gold(Look.edge(f, Look.WHITE, if small then 3 else 4.5))
	local scale = Instance.new("UIScale")
	scale.Parent = f
	-- A fine line inside the edge, and light coming off the crown.
	local clip = Look.box(f, "Clip", UDim2.fromScale(1, 1))
	clip.ClipsDescendants = true
	Look.round(clip, corner)
	local beams = Look.beams(clip, "Beams", side * 4.4, UDim2.fromOffset(left / 2 + 2, high / 2), Palette.Gold, 7)
	for _, b in beams:GetChildren() do
		if b:IsA("Frame") then
			b.BackgroundTransparency = 0.72
		end
	end
	local inset = if small then 5 else 8
	local fine = Look.box(clip, "Fine", UDim2.new(1, -inset * 2, 1, -inset * 2), UDim2.fromOffset(inset, inset))
	Look.round(fine, corner - inset + 2)
	Look.edge(fine, Palette.Gold, 1, 0.55)
	local shine = Look.box(clip, "Shine", UDim2.new(0, high * 0.5, 2, 0), UDim2.fromScale(-0.3, -0.5), PALE, 0.82)
	shine.Rotation = 18

	-- Their face.
	local ring = Look.box(f, "Ring", UDim2.fromOffset(side, side), UDim2.new(0, left / 2 + 2, 0.5, if small then 5 else 9), Look.WHITE)
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.ZIndex = 2
	Look.round(ring, side)
	gold(ring)
	local band = if small then 4 else 6
	local face = Look.box(ring, "Face", UDim2.new(1, -band * 2, 1, -band * 2), UDim2.fromOffset(band, band), Color3.fromRGB(104, 74, 168))
	Look.round(face, side)
	Look.edge(face, Color3.fromRGB(120, 66, 8), if small then 1.5 else 2.5)
	local pic = Instance.new("ImageLabel")
	pic.Name = "Head"
	pic.BackgroundTransparency = 1
	pic.Size = UDim2.fromScale(1, 1)
	pic.Image = string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", math.max(1, said.who))
	pic.Parent = face
	Look.round(pic, side)
	-- Their crown, on it.
	local across = side * 0.98
	local crown = Look.model(f, "Crown", function(world)
		Crown.build(CFrame.new(0, -1.45, 0), world)
	end, Vector3.new(0, 2, -10.4), Vector3.new(0, 0, 0), 24)
	crown.Size = UDim2.fromOffset(across, across)
	crown.AnchorPoint = Vector2.new(0.5, 0.5)
	crown.Rotation = -14
	crown.ZIndex = 4
	local rest = UDim2.new(0, left / 2 + 2 - side * 0.2, 0.5, (if small then 5 else 9) - side * 0.56)

	-- Their name, and what they are.
	local top = math.floor((high - head - rows * line) / 2)
	local big = if small then 17 else 27
	big = math.min(big, math.floor((room - (if small then 62 else 104)) / (math.max(1, #said.name) * 0.62)))
	local name = Look.text(f, "Who", big, true, Look.WHITE)
	name.Text = said.name
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Position = UDim2.fromOffset(left, top)
	name.Size = UDim2.fromOffset(room, head - (if small then 3 else 6))
	name.ZIndex = 3
	gold(name)
	local tag = Look.box(f, "Owner", UDim2.fromOffset(if small then 54 else 88, if small then 18 else 28), UDim2.fromOffset(left + Look.wide(said.name, math.floor(big * 1.1 + 0.5), true) + (if small then 8 else 14), top + (head - (if small then 3 else 6)) / 2), Look.WHITE)
	tag.AnchorPoint = Vector2.new(0, 0.5)
	tag.ZIndex = 3
	Look.round(tag, 8)
	gold(tag)
	local what = Look.text(tag, "Word", if small then 12 else 18, true, Color3.fromRGB(74, 36, 6))
	what.Text = "OWNER"
	what.Size = UDim2.fromScale(1, 1)
	local words = Look.text(f, "Words", size, true, Look.WHITE)
	words.Text = said.text
	words.TextWrapped = true
	words.TextXAlignment = Enum.TextXAlignment.Left
	words.TextYAlignment = Enum.TextYAlignment.Top
	words.Position = UDim2.fromOffset(left, top + head)
	words.Size = UDim2.fromOffset(room, rows * line + 4)
	words.ZIndex = 3
	words.MaxVisibleGraphemes = 0
	Look.outline(words, if small then 1.5 else 2.5, Color3.fromRGB(18, 8, 38))

	local letters = utf8.len(said.text) or #said.text
	local camera = crown:FindFirstChildOfClass("Camera") :: Camera
	local landed = false
	local card: Card
	card = { frame = f, scale = scale, high = high, takes = LANDS + letters / FAST, step = function(age: number)
		-- (It drops onto the ring, gives a little under its own weight, and goes on turning slowly.)
		local x = math.clamp((age - 0.16) / (LANDS - 0.16), 0, 1)
		local give = if age > LANDS then math.exp(-(age - LANDS) * 9) * math.sin((age - LANDS) * 26) else 0
		crown.Position = rest + UDim2.fromOffset(0, -(1 - x * x) * side * 1.1 + give * side * 0.05)
		crown.Rotation = -14 + (1 - x) * 26 - give * 7
		crown.ImageTransparency = 1 - math.clamp(x * 3, 0, 1)
		local a = math.sin(age * 0.9) * 0.7
		camera.CFrame = CFrame.Angles(0, a, 0) * CFrame.lookAt(Vector3.new(0, 2, -10.4), Vector3.zero)
		if x >= 1 and not landed then
			landed = true
			Look.sound("ding")
		end
		beams.Rotation = age * 9
		shine.Position = UDim2.fromScale(-0.3 + math.clamp((age - LANDS) / 0.9, 0, 1) * 1.6, -0.5)
		local n = math.floor(math.max(0, age - LANDS) * FAST)
		words.MaxVisibleGraphemes = if n >= letters then -1 else n
	end }
	card.step(0)
	return card
end

return Decree
