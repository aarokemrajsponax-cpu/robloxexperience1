--!strict
-- Auras (the Gem Shop): a glow round every guest who wears one, drawn on this screen for each of
-- them from what the server says they wear (the "Aura" attribute). Sparkles, mist, embers or
-- smoke in the aura's colours, or little glyphs circling them (hearts, clovers, a crown of stars).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local GemList = require(ReplicatedStorage.Shared.GemShop)
local Wardrobe = require(ReplicatedStorage.Shared.Wardrobe)

local Auras = {}

-- (Further than this from the camera, an aura is out of sight and holds still.)
local FAR = 220

local rgb = Color3.fromRGB
local TEXTURES = {
	sparkles = "rbxasset://textures/particles/sparkles_main.dds",
	smoke = "rbxasset://textures/particles/smoke_main.dds",
	fire = "rbxasset://textures/particles/fire_main.dds",
}
local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, rgb(255, 70, 120)),
	ColorSequenceKeypoint.new(0.25, rgb(255, 200, 60)),
	ColorSequenceKeypoint.new(0.5, rgb(90, 240, 140)),
	ColorSequenceKeypoint.new(0.75, rgb(80, 170, 255)),
	ColorSequenceKeypoint.new(1, rgb(190, 100, 255)),
})

type Worn = { id: string, attachment: Attachment?, halo: Attachment?, orbit: { BasePart }, crown: boolean, root: BasePart, extra: { Instance }, beams: { Beam } }
local worn: { [Player]: Worn } = {}
-- (Build 110) A guest may wear a Gem Shop aura ("Aura") or a Boutique one ("WornAura"): the one
-- they put on last is the one everyone sees.
local AURA_ATTRS = { "WornAura", "Aura" }
local latest: { [Player]: string } = {}
local function auraId(p: Player): string?
	local first = latest[p]
	if first then
		local v = p:GetAttribute(first)
		if type(v) == "string" and v ~= "" then
			return v
		end
	end
	for _, a in AURA_ATTRS do
		local v = p:GetAttribute(a)
		if type(v) == "string" and v ~= "" then
			return v
		end
	end
	return nil
end
local function auraItem(id: string?): any
	if not id then
		return nil
	end
	return GemList.byId[id] or Wardrobe.get(id)
end

local function holder(): Instance
	return Workspace:FindFirstChild("MaisonLocal") or Workspace
end

local function clear(p: Player)
	local w = worn[p]
	if not w then
		return
	end
	worn[p] = nil
	if w.attachment then
		w.attachment:Destroy()
	end
	if w.halo then
		w.halo:Destroy()
	end
	for _, part in w.orbit do
		part:Destroy()
	end
	for _, x in w.extra do
		x:Destroy()
	end
end

local function build(p: Player)
	clear(p)
	local item = auraItem(auraId(p))
	local character = p.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not item or item.kind ~= "aura" or not root or not root:IsA("BasePart") then
		return
	end
	local style = item.style
	local w: Worn = { id = item.id, attachment = nil, halo = nil, orbit = {}, crown = style.crown == true, root = root, extra = {}, beams = {} }
	-- (Build 110) An aurora: curtains of light in its two colours, standing round the guest and
	-- swaying slowly, like the northern lights.
	if type(style.aurora) == "table" and typeof(style.aurora[1]) == "Color3" then
		local a1 = style.aurora[1] :: Color3
		local a2 = if typeof(style.aurora[2]) == "Color3" then style.aurora[2] :: Color3 else a1
		for k = 0, 4 do
			local ang = k / 5 * math.pi * 2
			local r = 2.3
			local low = Instance.new("Attachment")
			low.Name = "MaisonAuroraLow"
			low.Position = Vector3.new(math.cos(ang) * r, -2.7, math.sin(ang) * r)
			low.Parent = root
			local high = Instance.new("Attachment")
			high.Name = "MaisonAuroraHigh"
			high.Position = Vector3.new(math.cos(ang + 0.5) * r, 2.6, math.sin(ang + 0.5) * r)
			high.Parent = root
			local b = Instance.new("Beam")
			b.Name = "Aurora"
			b.Attachment0 = low
			b.Attachment1 = high
			b.Color = ColorSequence.new(a1, a2)
			b.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.25, 0.55),
				NumberSequenceKeypoint.new(0.75, 0.6),
				NumberSequenceKeypoint.new(1, 1),
			})
			b.LightEmission = 1
			b.LightInfluence = 0
			b.Width0 = 1.4
			b.Width1 = 2.2
			b.FaceCamera = true
			b.Segments = 12
			b.CurveSize0 = 1.2
			b.CurveSize1 = -1.2
			b.Parent = low
			table.insert(w.extra, low)
			table.insert(w.extra, high)
			table.insert(w.beams, b)
		end
	end
	if style.particle then
		local att = Instance.new("Attachment")
		att.Name = "MaisonAura"
		att.Position = Vector3.new(0, -1, 0)
		att.Parent = root
		w.attachment = att
		local e = Instance.new("ParticleEmitter")
		e.Name = "Aura"
		e.Texture = TEXTURES[style.particle] or TEXTURES.sparkles
		-- (Build 96: a size up, half again as many, glowing harder: seen across a room.)
		e.Rate = (style.rate or 16) * 1.6
		e.Lifetime = NumberRange.new(1.2, 2.2)
		e.Speed = NumberRange.new(0.6, 2.2)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Acceleration = Vector3.new(0, if style.particle == "fire" then 3 else 1.2, 0)
		e.LightEmission = if style.particle == "smoke" then 0 else 1
		e.Size = if style.particle == "smoke" then NumberSequence.new(2, 3.6) elseif style.particle == "fire" then NumberSequence.new(0.85, 0) else NumberSequence.new(0.65, 0)
		e.Transparency = if style.particle == "smoke" then NumberSequence.new(0.55, 1) else NumberSequence.new(0, 1)
		if style.rainbow then
			e.Color = RAINBOW
		elseif type(style.colours) == "table" and #style.colours >= 2 then
			e.Color = ColorSequence.new(style.colours[1], style.colours[2])
		elseif type(style.colours) == "table" and #style.colours == 1 then
			e.Color = ColorSequence.new(style.colours[1])
		end
		-- (Round the whole body, not a point.)
		e.Shape = Enum.ParticleEmitterShape.Box
		e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		e.Parent = att
		if typeof(style.mist) == "Color3" then
			local m = Instance.new("ParticleEmitter")
			m.Name = "Mist"
			m.Texture = TEXTURES.smoke
			m.Rate = 4
			m.Lifetime = NumberRange.new(1.5, 2.5)
			m.Speed = NumberRange.new(0.3, 0.8)
			m.Size = NumberSequence.new(1.4, 3)
			m.Transparency = NumberSequence.new(0.7, 1)
			m.Color = ColorSequence.new(style.mist)
			m.Parent = att
		end
	end
	if type(style.glyph) == "string" then
		for _ = 1, (style.orbit or 5) do
			local part = Instance.new("Part")
			part.Name = "AuraGlyph"
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.CastShadow = false
			part.Transparency = 1
			part.Size = Vector3.new(0.2, 0.2, 0.2)
			part.CFrame = root.CFrame
			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromScale(1.5, 1.5)
			bb.LightInfluence = 0
			bb.MaxDistance = 80
			bb.Parent = part
			local t = Instance.new("TextLabel")
			t.BackgroundTransparency = 1
			t.Size = UDim2.fromScale(1, 1)
			t.TextScaled = true
			t.Text = style.glyph
			t.Parent = bb
			part.Parent = holder()
			table.insert(w.orbit, part)
		end
	end
	-- (Build 96) Every aura also glows: a light in its colour round the guest, and a soft ring of
	-- light turning at their feet.
	local main = if style.rainbow then rgb(255, 200, 240) elseif type(style.colours) == "table" and typeof(style.colours[1]) == "Color3" then style.colours[1] elseif typeof(style.mist) == "Color3" then style.mist else rgb(255, 220, 150)
	local feet = Instance.new("Attachment")
	feet.Name = "MaisonAuraHalo"
	feet.Position = Vector3.new(0, -2.9, 0)
	feet.Parent = root
	local light = Instance.new("PointLight")
	light.Color = main
	light.Range = 10
	light.Brightness = 1.4
	light.Shadows = false
	light.Parent = feet
	local halo = Instance.new("ParticleEmitter")
	halo.Name = "Halo"
	halo.Texture = TEXTURES.sparkles
	halo.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	halo.EmissionDirection = Enum.NormalId.Top
	halo.Speed = NumberRange.new(0.02)
	halo.SpreadAngle = Vector2.new(0, 0)
	halo.Lifetime = NumberRange.new(1.4)
	halo.Rate = 2.5
	halo.Size = NumberSequence.new(4.6, 6)
	halo.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.55), NumberSequenceKeypoint.new(1, 1) })
	halo.RotSpeed = NumberRange.new(40)
	halo.LightEmission = 1
	halo.Color = if style.rainbow then RAINBOW else ColorSequence.new(main)
	halo.Parent = feet
	w.halo = feet
	worn[p] = w
end

local function watch(p: Player)
	for _, a in AURA_ATTRS do
		p:GetAttributeChangedSignal(a):Connect(function()
			local v = p:GetAttribute(a)
			if type(v) == "string" and v ~= "" then
				latest[p] = a
			end
			build(p)
		end)
	end
	p.CharacterAdded:Connect(function()
		task.wait(0.5)
		build(p)
	end)
	if p.Character then
		build(p)
	end
end

function Auras.start()
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(function(p: Player)
		clear(p)
		latest[p] = nil
	end)
	-- The circling glyphs go round.
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		-- (Only the auras near enough to be seen turn, every piece moved in one call.)
		local camera = Workspace.CurrentCamera
		local eye = if camera then camera.CFrame.Position else nil
		local parts: { BasePart } = {}
		local frames: { CFrame } = {}
		for _, w in worn do
			-- (The aurora's curtains sway.)
			for i, b in w.beams do
				local sway = math.sin(t * 0.9 + i * 1.3)
				b.CurveSize0 = 1.2 + sway * 0.9
				b.CurveSize1 = -1.2 + sway * 0.7
			end
		end
		for p, w in worn do
			if #w.orbit > 0 then
				if not w.root.Parent then
					clear(p)
					continue
				end
				local centre = w.root.Position
				if eye and (centre - eye).Magnitude > FAR then
					continue
				end
				local n = #w.orbit
				for i, part in w.orbit do
					local a = t * (if w.crown then 1.2 else 1.6) + i / n * math.pi * 2
					local r = if w.crown then 1.1 else 2.6
					local y = if w.crown then 3.3 else math.sin(t * 2 + i) * 0.8
					table.insert(parts, part)
					table.insert(frames, CFrame.new(centre + Vector3.new(math.cos(a) * r, y, math.sin(a) * r)))
				end
			end
		end
		if #parts > 0 then
			Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end

Auras.build = build

return Auras
