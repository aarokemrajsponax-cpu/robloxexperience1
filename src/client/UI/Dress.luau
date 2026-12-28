--!strict
-- Trails, auras and wings in the menus: a small picture of each for its tile, and a big one of you
-- wearing it. The big one is Roblox's own picture of this player's character, with the style drawn
-- round it from the sheets (Shared/Art), or in 3D until those have their numbers.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Art = require(ReplicatedStorage.Shared.Art)
local Bandit = require(ReplicatedStorage.Shared.Models.Bandit)
local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Style = require(ReplicatedStorage.Shared.Models.Style)
local Look = require(script.Parent.Look)

local Dress = {}
Dress.me = 0 -- this player's UserId (set by Controllers/Home)
Dress.calm = false

-- Which piece circles somebody in each. (The rest have plain motes, in their own colours.)
local PIECE: { [string]: string } = { Blizzard = "Snowfall" }
for _, name in { "Snowfall", "Emerald", "Lucky", "Petalfall", "Windfall", "Sunbeams", "Spirits", "Starburst", "Heartbeat", "Tempest", "Lagoon", "Stardust", "Bonfire", "Orbit" } do
	PIECE[name] = name
end

local moving: { { piece: ImageLabel, x: number, y: number, k: number } } = {}

-- `colour`: for the white ones.
local function lay(parent: Instance, name: string, kind: string, x: number, y: number, w: number, h: number, colour: Color3?, turn: number?, z: number?): ImageLabel?
	local i = Art.put(parent, name, kind)
	if i then
		i.AnchorPoint = Vector2.new(0.5, 0.5)
		i.Position = UDim2.fromScale(x, y)
		i.Size = UDim2.fromOffset(w, h)
		i.ScaleType = Enum.ScaleType.Stretch
		i.Rotation = turn or 0
		i.ZIndex = z or 1
		if colour then
			i.ImageColor3 = colour
		end
	end
	return i
end
local function glow(parent: Instance, x: number, w: number, h: number, colour: Color3, fade: number)
	local i = lay(parent, "Glow", "style Glow", x, 0.5, w, h, colour)
	if i then
		i.ImageTransparency = fade
	end
end
local function piece(parent: Instance, name: string, x: number, y: number, size: number, turn: number, z: number): ImageLabel?
	local about = Config.Styles[name]
	local which = PIECE[name]
	return lay(parent, "Piece", "piece " .. (which or "Motes"), x, y, size, size, if which then nil else about.colour, turn, z)
end
-- A ribbon, from its bright end to its deep one, fading away.
local function ribbon(parent: Instance, x: number, y: number, w: number, h: number, from: Color3, to: Color3, turn: number, z: number)
	local i = lay(parent, "Ribbon", "style Ribbon", x, y, w, h, nil, turn, z)
	if i then
		local g = Look.shade(i, from, to, 0)
		g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0.05), NumberSequenceKeypoint.new(1, 0.6) })
	end
end

-- In 3D, without anybody in it: round where somebody would stand.
local function model(parent: Instance, name: string): ViewportFrame
	local near = Config.Styles[name].kind == "crown"
	return Look.model(parent, "Picture", function(world)
		Style.build(name, world, true)
	end, Vector3.new(0, if near then 2.3 else 0.8, if near then -8 else -11), Vector3.new(0, if near then 2.1 else 0.3, 0), 26)
end
-- And close to, for an aura.
local function token(parent: Instance, name: string)
	Look.model(parent, "Picture", function(world)
		Style.token(name, world)
	end, Vector3.new(0, 0, -Style.far(name)), Vector3.zero, 26)
end
-- A trail as streaks of light, thick to thin: bright where it leaves you, fading as it falls away.
-- { how far along it starts, down, long, high }
local STREAKS: { { number } } = { { 0.1, 0.22, 0.62, 0.17 }, { 0.02, 0.5, 0.94, 0.27 }, { 0.16, 0.78, 0.5, 0.15 } }
local function streaks(parent: Instance, name: string, x: number, y: number, w: number, h: number, turn: number, z: number)
	local s = Config.Styles[name]
	local all = Look.box(parent, "Streaks", UDim2.fromOffset(w, h), UDim2.fromScale(x, y))
	all.AnchorPoint = Vector2.new(0.5, 0.5)
	all.Rotation = turn
	all.ZIndex = z
	for k, p in STREAKS do
		local f = Look.box(all, "Streak", UDim2.fromOffset(w * p[3], h * p[4]), UDim2.fromOffset(w * p[1], h * p[2] - h * p[4] / 2), Look.WHITE)
		Look.round(f, -1)
		local bright = Palette.shade(s.colour, if k == 2 then 0.45 else 0.2)
		local g = Look.shade(f, bright, if Style.grand(name) and k ~= 2 then Palette.shade(s.colour, 0.5) else s.to, 0)
		g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.45, 0.1), NumberSequenceKeypoint.new(1, 1) })
	end
	if s.price == 0 then
		-- (The ones that are earned leave sparks as well.)
		for _, p in { { 0.66, 0.14, 0.15 }, { 0.84, 0.36, 0.1 }, { 0.72, 0.86, 0.12 } } do
			local d = Look.box(all, "Spark", UDim2.fromOffset(h * p[3], h * p[3]), UDim2.fromScale(p[1], p[2]), Palette.shade(s.colour, 0.7))
			d.AnchorPoint = Vector2.new(0.5, 0.5)
			d.Rotation = 45
			Look.round(d, 2)
		end
	end
end

-- What's in the Starter Pack is always drawn in 3D: the raccoon, and the scarf. (Used on the Deals page too.)
function Dress.bandit(parent: Instance, loot: boolean?): ViewportFrame
	return Look.model(parent, "Bandit", function(world)
		Bandit.show(world, CFrame.Angles(0, if loot then 0.12 else 0.35, 0), loot)
	end, if loot then Vector3.new(0.6, 3.1, -16) else Vector3.new(0.35, 2.4, -10), if loot then Vector3.new(0.6, 2.4, 0) else Vector3.new(0.35, 1.85, 0), 26)
end
function Dress.scarf(parent: Instance): ViewportFrame
	return Look.model(parent, "Scarf", function(world)
		Bandit.scarf(world)
	end, Vector3.new(0.5, 1.0, -7.4), Vector3.new(0.5, 0, 0), 26)
end

-- The small one, filling a box `w` by `h`.
function Dress.tile(parent: Instance, name: string, w: number, h: number)
	local s = Config.Styles[name]
	local size = math.min(w, h)
	if s.kind == "sidekick" or s.cloth then
		local v = if s.cloth then Dress.scarf(parent) else Dress.bandit(parent)
		v.Size = UDim2.fromScale(1, 1)
		return
	end
	if not Art.has("style Ribbon") then
		if s.kind == "trail" then
			streaks(parent, name, 0.5, 0.5, w * 0.84, size * 0.72, -12, 2)
		elseif s.kind == "aura" then
			token(parent, name)
		else
			model(parent, name)
		end
		return
	end
	glow(parent, 0.5, size * 1.3, size * 1.3, Palette.shade(s.colour, 0.2), 0.55)
	if s.kind == "trail" then
		if Style.grand(name) then
			ribbon(parent, 0.5, 0.66, w * 0.92, size * 0.36, Palette.shade(s.colour, 0.4), s.colour, 6, 1)
		end
		ribbon(parent, 0.5, 0.5, w * 0.98, size * 0.52, s.colour, s.to, -14, 2)
		if s.price == 0 then
			lay(parent, "Spark", "style Spark", 0.76, 0.2, size * 0.36, size * 0.36, Look.WHITE, 0, 3)
			lay(parent, "Spark", "style Spark", 0.24, 0.8, size * 0.24, size * 0.24, Look.WHITE, 0, 3)
		end
	elseif s.kind == "wings" or s.kind == "crown" then
		lay(parent, "Piece", "piece " .. name, 0.5, 0.5, size, size)
	elseif name == "Halo" or name == "Crowned" then
		lay(parent, "Piece", "piece " .. name, 0.5, 0.5, size * 0.9, size * 0.9)
	else
		piece(parent, name, 0.5, 0.48, size * 0.74, 0, 2)
		piece(parent, name, 0.17, 0.76, size * 0.3, -24, 1)
		piece(parent, name, 0.85, 0.24, size * 0.28, 20, 1)
	end
end

-- Round you, for an aura: { across, down, size, turn, in front }.
local ROUND: { { any } } = { { 0.13, 0.2, 0.2, -14, true }, { 0.87, 0.17, 0.19, 16, true }, { 0.07, 0.52, 0.16, 20, false }, { 0.93, 0.5, 0.17, -20, false }, { 0.2, 0.8, 0.15, 8, true }, { 0.81, 0.79, 0.16, -10, true }, { 0.31, 0.04, 0.12, 0, false }, { 0.7, 0.03, 0.12, 12, false } }

-- The big one: you, wearing it.
function Dress.stage(parent: Instance, name: string, w: number, h: number)
	table.clear(moving)
	local s = Config.Styles[name]
	local drawn = Art.has("style Ribbon")
	local trail = s.kind == "trail"
	local x = if trail or s.kind == "sidekick" then 0.3 else 0.5
	local you = Instance.new("ImageLabel")
	you.Name = "You"
	you.BackgroundTransparency = 1
	you.AnchorPoint = Vector2.new(0.5, 0.5)
	you.Size = UDim2.fromOffset(h * 0.98, h * 0.98)
	you.Position = UDim2.fromScale(x, 0.51)
	you.ScaleType = Enum.ScaleType.Fit
	you.ZIndex = 5
	you.Image = string.format("rbxthumb://type=Avatar&id=%d&w=420&h=420", math.max(1, Dress.me))
	if s.kind == "sidekick" or s.cloth then
		-- (You, and him or it beside you.)
		if drawn then
			glow(parent, 0.5, h * 1.9, h * 1.35, Palette.shade(s.colour, 0.1), 0.45)
		end
		local v = if s.cloth then Dress.scarf(parent) else Dress.bandit(parent)
		v.AnchorPoint = Vector2.new(0.5, 0.5)
		-- (On a narrow card, no bigger than there's room for beside you.)
		local size = math.min(h * 0.86, w * 0.66)
		v.Size, v.Position = UDim2.fromOffset(size, size), UDim2.new(1, -size * 0.5, 0.56, 0)
		v.ZIndex = 4
		you.Parent = parent
		return
	end
	if not drawn then
		if trail then
			streaks(parent, name, 0.64, 0.5, w * 0.66, h * 0.62, -6, 4)
		else
			model(parent, name).ZIndex = if s.kind == "wings" then 4 else 6
		end
		you.Parent = parent
		return
	end
	glow(parent, x, h * 1.7, h * 1.35, Palette.shade(s.colour, 0.1), 0.45)
	if trail then
		if Style.grand(name) then
			ribbon(parent, 0.68, 0.64, w * 0.66, h * 0.3, Palette.shade(s.colour, 0.45), s.colour, 5, 3)
		end
		ribbon(parent, 0.65, 0.47, w * 0.72, h * 0.56, s.colour, s.to, -5, 4)
		if s.price == 0 then
			for k, p in { { 0.62, 0.17, 0.16 }, { 0.84, 0.3, 0.12 }, { 0.72, 0.84, 0.14 }, { 0.93, 0.66, 0.1 }, { 0.5, 0.88, 0.09 } } do
				local i = lay(parent, "Spark", "style Spark", p[1], p[2], h * p[3], h * p[3], Palette.shade(s.colour, 0.6), 0, 6)
				if i then
					table.insert(moving, { piece = i, x = p[1], y = p[2], k = k })
				end
			end
		end
	elseif s.kind == "wings" then
		lay(parent, "Piece", "piece " .. name, 0.5, 0.4, h * 1.05, h * 1.05, nil, 0, 4)
	elseif s.kind == "crown" then
		lay(parent, "Piece", "piece " .. name, 0.5, 0.06, h * 0.3, h * 0.3, nil, 0, 6)
	else
		lay(parent, "Ring", "style Ring", 0.5, 0.92, h * 0.9, h * 0.3, s.colour, 0, 3)
		if name == "Halo" then
			lay(parent, "Piece", "piece Halo", 0.5, 0.2, h * 0.52, h * 0.52, nil, 0, 4)
		elseif name == "Crowned" then
			lay(parent, "Piece", "piece Crowned", 0.5, 0.04, h * 0.27, h * 0.27, nil, 0, 6)
		end
		for k, p in ROUND do
			local i = piece(parent, name, p[1], p[2], h * p[3] * (if PIECE[name] then 1.15 else 0.7), p[4], if p[5] then 6 else 2)
			if i then
				table.insert(moving, { piece = i, x = p[1], y = p[2], k = k })
			end
		end
	end
	you.Parent = parent
end

-- They drift about a little.
function Dress.step(now: number)
	if Dress.calm then
		return
	end
	for _, m in moving do
		if m.piece.Parent then
			m.piece.Position = UDim2.fromScale(m.x + math.sin(now * 0.9 + m.k * 1.7) * 0.012, m.y + math.sin(now * 1.3 + m.k) * 0.022)
		end
	end
end

return Dress
