--!strict
-- A round's surprise, drawn: the golden moth on her way round, the crown on the cocoon it has chosen (and
-- a gold line round whoever's carrying it), the whirlwind, and stars coming down on their marks. The moth
-- and the whirlwind are where Shared/Surprise says, by the server's clock; the rest is told as it happens.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Kit = require(ReplicatedStorage.Shared.Kit)
local Models = require(ReplicatedStorage.Shared.Models.Surprises)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Style = require(ReplicatedStorage.Shared.Models.Style)
local Surprise = require(ReplicatedStorage.Shared.Surprise)
local Look = require(script.Parent.Parent.UI.Look)
local CocoonView = require(script.Parent.CocoonView)
local Rig = require(script.Parent.Rig)

local SurpriseView = {}

type Star = { model: Model, root: BasePart, mark: { BasePart }, at: Vector3, born: number, lands: number }
type Shown = { kind: string, seed: number, model: Model, root: BasePart, rig: Rig.Rig?, line: Highlight? }
local shown: Shown? = nil
local stars: { Star } = {}

local folder: Folder? = nil
local function stage(): Folder
	local f = folder
	if f and f.Parent then
		return f
	end
	local new = Instance.new("Folder")
	new.Name = "SurpriseModels"
	new.Parent = Workspace
	folder = new
	return new
end

-- Its name over it, like a cocoon's: something to look for from the other side of the arena.
local function tag(on: BasePart, name: string, colour: Color3, high: number)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Tag"
	gui.Size = UDim2.fromOffset(170, 28)
	gui.StudsOffsetWorldSpace = Vector3.new(0, high, 0)
	gui.AlwaysOnTop = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.LightInfluence = 0
	gui.Adornee = on
	gui.Parent = on
	local text = Look.text(gui, "Name", 18, true, colour)
	text.Size = UDim2.fromScale(1, 1)
	text.Text = name
	Look.outline(text, 2.5)
end

local function put(kind: string, seed: number): Shown
	local s: Shown
	if kind == "Crown" then
		local m = Kit.model(nil, "Crown")
		local root = Kit.block(m, "Root", Vector3.new(0.4, 0.4, 0.4), CFrame.new(), Palette.Gold, { fade = 1, shadow = false })
		Style.crown(m, CFrame.new(), 3)
		Kit.light(root, Palette.Gold, 1.6, 14)
		local line = Instance.new("Highlight")
		line.Name = "Crowned"
		line.FillTransparency = 1
		line.OutlineColor = Palette.Gold
		line.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		line.Enabled = false
		line.Parent = root
		s = { kind = kind, seed = seed, model = m, root = root, rig = Rig.bind(m, root, nil), line = line }
	else
		local built = if kind == "Moth" then Models.moth() else Models.whirl(kind, Config.Surprises[kind].reach or 4)
		if kind == "Moth" then
			Kit.light(built.root, Models.GOLD, 1.6, 14)
			tag(built.root, Config.Surprises.Moth.name, Palette.shade(Palette.Gold, 0.3), 3.6)
		else
			tag(built.root, Config.Surprises[kind].name, Palette.White, Models.RINGS * Models.TALL + 3)
		end
		s = { kind = kind, seed = seed, model = built.model, root = built.root, rig = Rig.bind(built.model, built.root, built.joints), line = nil }
	end
	s.model.Parent = stage()
	return s
end

local function away()
	local s = shown
	if s then
		s.model:Destroy()
		shown = nil
	end
end

function SurpriseView.star(at: Vector3, now: number, wait: number)
	local built = Models.star()
	Rig.bind(built.model, built.root, nil)
	built.model.Parent = stage()
	table.insert(stars, { model = built.model, root = built.root, mark = Models.mark(stage(), at, (Config.Surprises.Stars.reach or 6) * 2), at = at, born = now, lands = now + wait })
end

local FROM = Vector3.new(18, 62, -14)
local function fall(now: number)
	for k = #stars, 1, -1 do
		local s = stars[k]
		local t = (now - s.born) / (s.lands - s.born)
		if t >= 1 then
			s.model:Destroy()
			for _, p in s.mark do
				p:Destroy()
			end
			table.remove(stars, k)
		else
			-- (The mark first, filling in; the star itself only for the last part of it.)
			local down = math.clamp((t - 0.45) / 0.55, 0, 1)
			local at = s.at + FROM * (1 - down * down)
			s.root.CFrame = CFrame.lookAt(at, at + Vector3.new(0, 0, -1), FROM.Unit)
			s.mark[#s.mark].Transparency = 0.85 - t * 0.5
		end
	end
end

-- The cocoon the crown is on.
local function chosen(id: number): BasePart?
	local all = Workspace:FindFirstChild("Cocoons")
	for _, part in if all then all:GetChildren() else {} do
		if part:IsA("BasePart") and part:GetAttribute("Id") == id then
			return part
		end
	end
	return nil
end

-- `kind`: what's on (nil: nothing), `from` when it begins by the server's clock. `holder`: whoever is
-- carrying a cocoon, by their fighter's id.
function SurpriseView.step(now: number, serverNow: number, kind: string?, from: number, seed: number, on: number?, holder: (id: unknown) -> Model?, calm: boolean)
	fall(now)
	local about = if kind then Config.Surprises[kind] else nil
	local t = serverNow - from
	if not kind or not about or kind == "Stars" or t > (about.time or math.huge) + 0.2 then
		away()
		return
	end
	local s = shown
	if not s or s.kind ~= kind or s.seed ~= seed or not s.model.Parent then
		away()
		s = put(kind, seed)
		shown = s
	end
	if not s then
		return
	end
	if kind == "Crown" then
		local part = if on then chosen(on) else nil
		local egg = if part then CocoonView.modelOf(part) else nil
		local seat = if egg and egg.PrimaryPart then egg.PrimaryPart.CFrame.Position elseif part then part.CFrame.Position else nil
		if seat then
			-- (Down out of the sky, and on.)
			local down = math.clamp(-t / Config.Surprise.warn, 0, 1)
			s.root.CFrame = CFrame.new(seat + Vector3.new(0, 3.1 + 40 * down * down, 0)) * CFrame.Angles(0, if calm then 0 else now * 0.9, 0)
		end
		local line = s.line
		if line and part then
			local by = if t >= 0 and part:GetAttribute("State") == "held" then holder(part:GetAttribute("Holder")) else nil
			if by then
				line.Adornee = by
			end
			line.Enabled = by ~= nil
		end
	elseif kind == "Moth" then
		local at, look = Surprise.at(kind, seed, t)
		local p = at + Vector3.new(0, Surprise.high(t), 0)
		s.root.CFrame = CFrame.lookAt(p, p + look) * CFrame.Angles(0.12, 0, 0)
		local beat = math.sin(now * 13)
		if s.rig then
			Rig.turn(s.rig, "wingL", CFrame.Angles(0, 0, -0.35 - beat * 0.75))
			Rig.turn(s.rig, "wingR", CFrame.Angles(0, 0, 0.35 + beat * 0.75))
		end
	else
		local at, look = Surprise.at(kind, seed, math.max(0, t))
		-- (Until it begins only its mark is there, where it's going to rise.)
		s.root.CFrame = CFrame.new(at)
		local grown = math.min(1, (t + 0.6) / 1.2, ((about.time or 0) - t + 0.1) / 0.5)
		if s.rig then
			for k = 1, Models.RINGS do
				local up = math.clamp(grown * 1.5 - k * 0.06, 0, 1)
				-- (It leans into where it's going, and sways.)
				local lean = look * ((k - 1) * 0.16) + Vector3.new(math.sin(now * 2.3 + k * 0.6), 0, math.cos(now * 1.9 + k * 0.6)) * (0.05 * k)
				Rig.turn(s.rig, "ring" .. k, CFrame.new(lean - Vector3.new(0, (1 - up) * (k * Models.TALL + 6), 0)) * CFrame.Angles(0, -now * (if calm then 2 else 9 - k * 0.7), 0))
			end
			Rig.turn(s.rig, "mark", CFrame.Angles(0, now * 0.8, 0))
		end
	end
end

function SurpriseView.clear()
	away()
	for _, s in stars do
		s.model:Destroy()
		for _, p in s.mark do
			p:Destroy()
		end
	end
	table.clear(stars)
end

return SurpriseView
