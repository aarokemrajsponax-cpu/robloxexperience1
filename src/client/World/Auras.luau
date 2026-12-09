--!strict
-- Auras (the Gem Shop): a glow round every guest who wears one, drawn on this screen for each of
-- them from what the server says they wear (the "Aura" attribute). Sparkles, mist, embers or
-- smoke in the aura's colours, or little glyphs circling them (hearts, clovers, a crown of stars).
--
-- (Build 127) An aura is as grand as it is rare:
--   every one wraps the whole body (its sparks come off a box the size of you, not a point), with
--   a light in its colour and a ring turning at your feet;
--   Rare and up: tongues of it licking up off you, like flames (embers burn, frost drifts);
--   Epic and up: ribbons of light spiralling round you, feet to crown;
--   Legendary and up: a magic circle on the floor round you (two rings of light, a star between
--   them, turning), sparks rising out of it, and four swirling ribbons;
--   Mythic: a wider circle, runes round it turning the other way, six ribbons and a pillar of
--   light. Built of neon pieces welded to the guest (seen through, never in the way, hidden in a
--   Suite like the rest of them); the circle turns by one weld per guest, and only near the camera.
--   How much of it is drawn follows this screen's quality (src/client/Quality).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local GemList = require(ReplicatedStorage.Shared.GemShop)
local Wardrobe = require(ReplicatedStorage.Shared.Wardrobe)
local Quality = require(script.Parent.Parent.Quality)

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

type Spin = { weld: Weld, base: CFrame, speed: number }
type Swirl = { low: Attachment, high: Attachment, phase: number, r: number, feet: number, top: number }
type Worn = { id: string, attachment: Attachment?, halo: Attachment?, orbit: { BasePart }, crown: boolean, root: BasePart, extra: { Instance }, beams: { Beam }, spins: { Spin }, swirls: { Swirl } }

-- (Build 127) How rare an aura is: 1 (Common) to 6 (Mythic), the Boutique's word or the Gem Shop's.
local RANK = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythic = 6, Limited = 5 }
local function rankOf(item: any): number
	if GemList.byId[item.id] == item then
		return RANK[GemList.rarityOf(item)] or 2
	end
	return RANK[item.rarity or ""] or 2
end
Auras.rankOf = rankOf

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
	local w: Worn = { id = item.id, attachment = nil, halo = nil, orbit = {}, crown = style.crown == true, root = root, extra = {}, beams = {}, spins = {}, swirls = {} }
	local rank = rankOf(item)
	local q = Quality.level()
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
	-- (Build 127) A box the size of the guest, welded to them: what an aura gives off comes off all
	-- of them, head to foot.
	local body = Instance.new("Part")
	body.Name = "MaisonAuraBody"
	body.Size = Vector3.new(2.3, 4.8, 1.5)
	body.Transparency = 1
	body.CanCollide = false
	body.CanQuery = false
	body.CanTouch = false
	body.CastShadow = false
	body.Massless = true
	body.Anchored = false
	body.CFrame = root.CFrame * CFrame.new(0, -0.45, 0)
	local bw = Instance.new("WeldConstraint")
	bw.Part0 = root
	bw.Part1 = body
	bw.Parent = body
	body.Parent = character
	table.insert(w.extra, body)
	local c1: Color3 = if type(style.colours) == "table" and typeof(style.colours[1]) == "Color3" then style.colours[1] elseif typeof(style.mist) == "Color3" then style.mist elseif type(style.aurora) == "table" and typeof(style.aurora[1]) == "Color3" then style.aurora[1] else rgb(255, 220, 150)
	local c2: Color3 = if type(style.colours) == "table" and typeof(style.colours[2]) == "Color3" then style.colours[2] elseif type(style.aurora) == "table" and typeof(style.aurora[2]) == "Color3" then style.aurora[2] else c1:Lerp(Color3.new(1, 1, 1), 0.55)
	local seq = if style.rainbow then RAINBOW else ColorSequence.new(c1, c2)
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
		-- (Build 127: and more again the rarer it is.)
		e.Rate = (style.rate or 16) * 1.6 * (0.8 + rank * 0.2) * q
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
		e.Parent = body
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
	-- (Build 127) Rare and up: it licks up off you like flames (embers burn; frost and smoke drift).
	if rank >= 3 then
		local kind = style.particle
		local flame = Instance.new("ParticleEmitter")
		flame.Name = "Flames"
		flame.Texture = if kind == "fire" then TEXTURES.fire elseif kind == "smoke" or typeof(style.mist) == "Color3" then TEXTURES.smoke else TEXTURES.sparkles
		flame.Color = seq
		flame.LightEmission = if kind == "smoke" then 0.2 else 1
		flame.LightInfluence = 0
		flame.EmissionDirection = Enum.NormalId.Top
		flame.Shape = Enum.ParticleEmitterShape.Box
		flame.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		local s0 = if kind == "fire" then 1.5 elseif kind == "smoke" or typeof(style.mist) == "Color3" then 1.3 else 0.75
		local grow = 1 + (rank - 3) * 0.18
		flame.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, s0 * 0.5 * grow), NumberSequenceKeypoint.new(0.3, s0 * grow), NumberSequenceKeypoint.new(1, 0) })
		flame.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.95), NumberSequenceKeypoint.new(0.2, if kind == "smoke" then 0.55 else 0.25), NumberSequenceKeypoint.new(1, 1) })
		flame.Speed = NumberRange.new(2.2, 4.4)
		flame.SpreadAngle = Vector2.new(14, 14)
		flame.Acceleration = Vector3.new(0, 3.5, 0)
		flame.Drag = 1.2
		flame.Lifetime = NumberRange.new(0.5, 0.95)
		flame.RotSpeed = NumberRange.new(-60, 60)
		flame.Rotation = NumberRange.new(0, 360)
		flame.Rate = (22 + rank * 8) * q
		flame.Parent = body
	end
	-- (Build 127) Epic and up: ribbons of light spiralling round you; Legendary four, Mythic six.
	if rank >= 4 then
		local n = if rank >= 6 then 6 elseif rank >= 5 then 4 else 2
		for k = 1, n do
			local low = Instance.new("Attachment")
			low.Name = "MaisonSwirlLow"
			low.Parent = root
			local high = Instance.new("Attachment")
			high.Name = "MaisonSwirlHigh"
			high.Parent = root
			local b = Instance.new("Beam")
			b.Name = "Swirl"
			b.Attachment0 = low
			b.Attachment1 = high
			b.Color = if k % 2 == 0 then ColorSequence.new(c2, c1) else seq
			b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.25), NumberSequenceKeypoint.new(0.8, 0.35), NumberSequenceKeypoint.new(1, 1) })
			b.LightEmission = 1
			b.LightInfluence = 0
			b.Width0 = if rank >= 5 then 0.7 else 0.45
			b.Width1 = 0.08
			b.FaceCamera = true
			b.Segments = 16
			b.CurveSize0 = 2.6
			b.CurveSize1 = -2.6
			b.Parent = low
			local sw: Swirl = { low = low, high = high, phase = k / n * math.pi * 2, r = if rank >= 5 then 2.4 else 1.9, feet = -2.9, top = if rank >= 6 then 4.6 else 3.2 }
			table.insert(w.swirls, sw)
			table.insert(w.extra, low)
			table.insert(w.extra, high)
		end
	end
	-- (Build 127) Legendary and up: the magic circle on the floor, and sparks rising out of it.
	if rank >= 5 then
		local hum = character and character:FindFirstChildOfClass("Humanoid")
		local feetY = -((if hum then hum.HipHeight else 2) + root.Size.Y / 2) + 0.08
		local radius = if rank >= 6 then 5.2 else 4.2
		local function hub(speed: number): Part
			local h = Instance.new("Part")
			h.Name = "MaisonCircleHub"
			h.Size = Vector3.new(0.2, 0.2, 0.2)
			h.Transparency = 1
			h.CanCollide = false
			h.CanQuery = false
			h.CanTouch = false
			h.CastShadow = false
			h.Massless = true
			h.CFrame = root.CFrame * CFrame.new(0, feetY, 0)
			local wd = Instance.new("Weld")
			wd.Part0 = root
			wd.Part1 = h
			wd.C0 = CFrame.new(0, feetY, 0)
			wd.Parent = h
			h.Parent = character
			table.insert(w.extra, h)
			table.insert(w.spins, { weld = wd, base = wd.C0, speed = speed })
			return h
		end
		local function bar(h: Part, from: Vector3, to: Vector3, thick: number, colour: Color3, transparency: number)
			local mid = (from + to) / 2
			local along = to - from
			if along.Magnitude < 1e-3 then
				return
			end
			local p = Instance.new("Part")
			p.Name = "Glyph"
			p.Material = Enum.Material.Neon
			p.Color = colour
			p.Transparency = transparency
			p.Size = Vector3.new(along.Magnitude, 0.05, thick)
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false
			p.Massless = true
			local local_ = CFrame.fromMatrix(mid, along.Unit, Vector3.new(0, 1, 0))
			p.CFrame = h.CFrame * local_
			local wd = Instance.new("Weld")
			wd.Part0 = h
			wd.Part1 = p
			wd.C0 = local_
			wd.Parent = p
			p.Parent = h
		end
		local function ring(h: Part, r: number, segments: number, thick: number, colour: Color3, transparency: number)
			for i = 0, segments - 1 do
				local a0 = i / segments * math.pi * 2
				local a1 = (i + 1) / segments * math.pi * 2
				bar(h, Vector3.new(math.cos(a0) * r, 0, math.sin(a0) * r), Vector3.new(math.cos(a1) * r, 0, math.sin(a1) * r), thick, colour, transparency)
			end
		end
		local outer = hub(0.55)
		local segments = Quality.count(28, 16)
		ring(outer, radius, segments, 0.22, c1, 0.1)
		ring(outer, radius * 0.86, segments, 0.1, c2, 0.3)
		-- A five-pointed star between the rings.
		local pts: { Vector3 } = {}
		for k = 0, 4 do
			local a = k / 5 * math.pi * 2 - math.pi / 2
			table.insert(pts, Vector3.new(math.cos(a) * radius * 0.84, 0, math.sin(a) * radius * 0.84))
		end
		for k = 1, 5 do
			bar(outer, pts[k], pts[(k + 1) % 5 + 1], 0.12, c2, 0.3)
		end
		if rank >= 6 then
			-- Runes round the outside, turning the other way, and an inner ring.
			local inner = hub(-0.9)
			ring(inner, radius * 0.45, Quality.count(16, 10), 0.14, c1, 0.2)
			for k = 0, 11 do
				local a = k / 12 * math.pi * 2
				local at = Vector3.new(math.cos(a) * radius * 1.12, 0, math.sin(a) * radius * 1.12)
				local side = Vector3.new(-math.sin(a), 0, math.cos(a)) * 0.28
				bar(inner, at - side, at + side, 0.28, c2, 0.15)
			end
			-- A pillar of light rising from the circle.
			local base = Instance.new("Attachment")
			base.Name = "MaisonPillarBase"
			base.Position = Vector3.new(0, feetY, 0)
			base.Parent = root
			local top = Instance.new("Attachment")
			top.Name = "MaisonPillarTop"
			top.Position = Vector3.new(0, feetY + 14, 0)
			top.Parent = root
			local pillar = Instance.new("Beam")
			pillar.Name = "Pillar"
			pillar.Attachment0 = base
			pillar.Attachment1 = top
			pillar.Color = seq
			pillar.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(0.5, 0.82), NumberSequenceKeypoint.new(1, 1) })
			pillar.LightEmission = 1
			pillar.LightInfluence = 0
			pillar.Width0 = radius * 1.4
			pillar.Width1 = radius * 0.9
			pillar.FaceCamera = true
			pillar.Parent = base
			table.insert(w.extra, base)
			table.insert(w.extra, top)
		end
		-- Sparks rising out of the circle.
		local rise = Instance.new("ParticleEmitter")
		rise.Name = "Rise"
		rise.Texture = TEXTURES.sparkles
		rise.Color = seq
		rise.LightEmission = 1
		rise.LightInfluence = 0
		rise.EmissionDirection = Enum.NormalId.Top
		rise.Shape = Enum.ParticleEmitterShape.Cylinder
		rise.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		rise.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
		rise.Transparency = NumberSequence.new(0, 1)
		rise.Speed = NumberRange.new(4, 8)
		rise.SpreadAngle = Vector2.new(4, 4)
		rise.Lifetime = NumberRange.new(0.9, 1.6)
		rise.Rate = (if rank >= 6 then 60 else 36) * q
		rise.Parent = outer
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
	local main = if style.rainbow then rgb(255, 200, 240) else c1
	local feet = Instance.new("Attachment")
	feet.Name = "MaisonAuraHalo"
	feet.Position = Vector3.new(0, -2.9, 0)
	feet.Parent = root
	local light = Instance.new("PointLight")
	light.Color = main
	light.Range = 8 + rank * 2
	light.Brightness = 1 + rank * 0.3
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
	halo.Size = NumberSequence.new(4 + rank * 0.5, 5.4 + rank * 0.7)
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
		-- (Build 127) The magic circles turn and the ribbons spiral, near the camera only.
		for _, w in worn do
			if (#w.spins > 0 or #w.swirls > 0) and w.root.Parent and not (eye and (w.root.Position - eye).Magnitude > FAR) then
				for _, s in w.spins do
					s.weld.C0 = s.base * CFrame.Angles(0, t * s.speed, 0)
				end
				for _, s in w.swirls do
					local a = t * 1.7 + s.phase
					s.low.Position = Vector3.new(math.cos(a) * s.r, s.feet, math.sin(a) * s.r)
					s.high.Position = Vector3.new(math.cos(a + 2.4) * s.r * 0.55, s.top, math.sin(a + 2.4) * s.r * 0.55)
				end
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
