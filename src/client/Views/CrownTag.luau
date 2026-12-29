--!strict
-- The owner's crown, turning over their head on the island, and a gold plate under it that says what they
-- are. The server says who that is (the player attribute "Owner"), and hides it while they're invisible.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Crown = require(ReplicatedStorage.Shared.Models.Crown)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Rig = require(script.Parent.Rig)
local Look = require(script.Parent.Parent.UI.Look)

local CrownTag = {}

local SIZE = 0.62
type Tag = { model: Model, root: Part, plate: BillboardGui, head: BasePart }
local tags: { [Player]: Tag } = {}
local time_ = 0

local function plate(head: BasePart): BillboardGui
	local g = Instance.new("BillboardGui")
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.Name = "CrownTag"
	g.Size = UDim2.fromScale(3.6, 0.92)
	g.StudsOffsetWorldSpace = Vector3.new(0, 2.7, 0)
	g.LightInfluence = 0
	g.MaxDistance = 110
	g.Adornee = head
	local f = Look.box(g, "Plate", UDim2.new(1, -8, 1, -8), UDim2.fromOffset(4, 4), Look.WHITE)
	Look.round(f, 0).CornerRadius = UDim.new(0.5, 0)
	Look.shade(f, Color3.fromRGB(255, 236, 160), Color3.fromRGB(236, 152, 28))
	Look.edge(f, Color3.fromRGB(96, 46, 6), 2)
	local t = Look.text(f, "Word", 20, true, Color3.fromRGB(86, 40, 4))
	t.TextScaled = true
	t.Text = "OWNER"
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5, 0.5)
	t.Size = UDim2.fromScale(0.8, 0.82)
	g.Parent = head
	return g
end

local function make(head: BasePart): Tag
	local m, root = Crown.build(CFrame.new(), nil, SIZE)
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
		end
	end
	Rig.bind(m, root)
	local e = Instance.new("ParticleEmitter")
	e.Name = "Sparks"
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(Palette.Yellow, Palette.White)
	e.LightEmission = 0.9
	e.Lifetime = NumberRange.new(0.7, 1.3)
	e.Speed = NumberRange.new(0.4, 1.4)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.3), NumberSequenceKeypoint.new(1, 0) })
	e.Rate = 7
	e.Parent = root
	m.Name = "OwnerCrown"
	m.Parent = Workspace
	return { model = m, root = root, plate = plate(head), head = head }
end

local function gone(player: Player)
	local t = tags[player]
	if t then
		tags[player] = nil
		t.model:Destroy()
		t.plate:Destroy()
	end
end

function CrownTag.step(dt: number)
	time_ += dt
	for player, t in tags do
		if player.Parent == nil or t.head.Parent == nil then
			gone(player)
		end
	end
	for _, player in Players:GetPlayers() do
		local on = player:GetAttribute("Owner") ~= nil and player:GetAttribute("Hidden") ~= true and player:GetAttribute("Place") == "home"
		local head = if on and player.Character then player.Character:FindFirstChild("Head") else nil
		local t = tags[player]
		if head and head:IsA("BasePart") then
			if t == nil or t.head ~= head then
				gone(player)
				t = make(head)
				tags[player] = t
			end
			-- (Upright whatever they're doing, turning slowly, and riding a little up and down.)
			t.root.CFrame = CFrame.new(head.CFrame.Position + Vector3.new(0, 4.35 + math.sin(time_ * 1.8) * 0.13, 0)) * CFrame.Angles(math.rad(7), 0, 0) * CFrame.Angles(0, time_ * 0.9, 0)
		elseif t then
			gone(player)
		end
	end
end

return CrownTag
