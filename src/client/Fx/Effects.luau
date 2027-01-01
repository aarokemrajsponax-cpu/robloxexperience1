--!strict
-- What you see when something happens: a comic word, a ring that spreads, a burst of bits, a jolt of
-- the camera. All of it is this screen's own, short, and thrown away when it's done.

local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Look = require(script.Parent.Parent.UI.Look)

local Effects = {}

-- (The effects keep a clock of their own, so they can hang in the air for a moment: Effects.hush.)
local clock = 0
type Live = { born: number, life: number, step: (t: number) -> (), done: () -> () }
local live: { Live } = {}
local random = Random.new()
local shake = 0
Effects.calm = false -- (Settings: no shaking)

local folder: Folder? = nil
local function home(): Folder
	local f = folder
	if f and f.Parent then
		return f
	end
	local new = Instance.new("Folder")
	new.Name = "Effects"
	new.Parent = Workspace
	folder = new
	return new
end

local function run(life: number, step: (t: number) -> (), done: () -> ())
	if #live > 90 then -- (a crowded fight on a small phone: the oldest go first)
		local oldest = table.remove(live, 1)
		if oldest then
			oldest.done()
		end
	end
	table.insert(live, { born = clock, life = life, step = step, done = done })
	step(0)
end

local function out(t: number): number
	return 1 - (1 - t) ^ 3
end
-- Past its size and back: the toy-like pop everything arrives with.
local function pop(t: number): number
	local c = 1.9
	return 1 + (c + 1) * (t - 1) ^ 3 + c * (t - 1) ^ 2
end
Effects.pop = pop
Effects.out = out

-- "BONK!"
function Effects.word(text: string, at: Vector3, colour: Color3, size: number?)
	local p = Kit.block(home(), "Word", Vector3.new(0.2, 0.2, 0.2), CFrame.new(at), colour, { fade = 1, shadow = false })
	local gui = Instance.new("BillboardGui")
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Size = UDim2.fromOffset(220, 60)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = 140
	gui.Parent = p
	local t = Look.text(gui, "Text", size or 30, true, colour)
	t.Size = UDim2.fromScale(1, 1)
	t.Text = text
	t.TextTruncate = Enum.TextTruncate.None
	t.Rotation = random:NextNumber(-6, 6)
	local edge = Look.outline(t, 3)
	local base = size or 30
	run(0.95, function(k)
		t.TextSize = math.max(1, base * (if k < 0.2 then pop(k / 0.2) else 1))
		t.Position = UDim2.fromOffset(0, -out(k) * 34)
		t.TextTransparency = math.clamp((k - 0.65) / 0.35, 0, 1)
		edge.Transparency = t.TextTransparency
	end, function()
		p:Destroy()
	end)
end

-- How much a hit did: a small number thrown up and dropped.
function Effects.number(n: number, at: Vector3, colour: Color3, size: number?)
	local p = Kit.block(home(), "Number", Vector3.new(0.2, 0.2, 0.2), CFrame.new(at), colour, { fade = 1, shadow = false })
	local gui = Instance.new("BillboardGui")
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Size = UDim2.fromOffset(120, 50)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = 110
	gui.Parent = p
	local t = Look.text(gui, "Text", size or 26, true, colour)
	t.Size = UDim2.fromScale(1, 1)
	t.Text = tostring(math.floor(n + 0.5))
	local edge = Look.outline(t, 2.5)
	local side = random:NextNumber(24, 46) * (if random:NextNumber() < 0.5 then -1 else 1)
	run(0.7, function(k)
		t.Position = UDim2.fromOffset(side * out(k), -70 * k + 86 * k * k)
		t.TextTransparency = math.clamp((k - 0.6) / 0.4, 0, 1)
		edge.Transparency = t.TextTransparency
	end, function()
		p:Destroy()
	end)
end

-- Whoever was hit lights up for a blink, so you can see that it landed.
function Effects.flash(model: Model, colour: Color3?)
	if model:FindFirstChild("Blink") then
		return
	end
	local h = Instance.new("Highlight")
	h.Name = "Blink"
	h.FillColor = colour or Palette.White
	h.OutlineTransparency = 1
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Adornee = model
	h.Parent = model
	run(0.18, function(k)
		h.FillTransparency = 0.25 + 0.75 * k
	end, function()
		h:Destroy()
	end)
end

-- A tall light where something has just appeared.
function Effects.column(at: Vector3, colour: Color3, life: number?)
	local p = Kit.cylinder(home(), "Column", 1, 60, CFrame.new(at + Vector3.new(0, 30, 0)), colour, { material = Enum.Material.Neon, shadow = false })
	run(life or 1.4, function(k)
		local w = math.max(0.1, 5 * math.min(1, k * 8) * (1 - k))
		p.Size = Vector3.new(60, w, w)
		p.Transparency = 0.35 + 0.65 * k
	end, function()
		p:Destroy()
	end)
end

-- A ring on the ground (or facing `way`), spreading out.
function Effects.ring(at: Vector3, colour: Color3, across: number, life: number?, way: CFrame?)
	local cf = CFrame.new(at) * (way or CFrame.new())
	local p = Kit.cylinder(home(), "Ring", 1, 0.3, cf, colour, { material = Enum.Material.Neon, shadow = false })
	run(life or 0.4, function(k)
		local w = math.max(0.2, across * out(k))
		p.Size = Vector3.new(0.3 * (1 - k) + 0.05, w, w)
		p.Transparency = 0.25 + 0.75 * k
	end, function()
		p:Destroy()
	end)
end

-- A great hoop, open in the middle, spreading out: over the whole island, or at you out of something's mouth.
function Effects.hoop(at: Vector3, colour: Color3, across: number, life: number, way: CFrame?)
	local cf = CFrame.new(at) * (way or CFrame.new())
	local count = if Effects.calm then 14 else 26
	local bars = Kit.ring(home(), "Hoop", 1, 0.3, 0.3, cf, { colour }, count, { material = Enum.Material.Neon, shadow = false })
	run(life, function(k)
		local w = math.max(1, across * out(k))
		local thick = across * 0.022 * (1 - k) + 0.1
		for n, p in bars do
			p.Size = Vector3.new(math.pi * w / count * 1.08, thick * 0.5, thick)
			p.CFrame = cf * CFrame.Angles(0, (n - 1) / count * math.pi * 2, 0) * CFrame.new(0, 0, w / 2)
			p.Transparency = 0.15 + 0.85 * k * k
		end
	end, function()
		for _, p in bars do
			p:Destroy()
		end
	end)
end

-- A dome that swells and is gone.
function Effects.dome(at: Vector3, colour: Color3, across: number, life: number?)
	local p = Kit.ball(home(), "Dome", 1, CFrame.new(at), colour, { material = Enum.Material.Neon, fade = 0.5, shadow = false })
	run(life or 0.35, function(k)
		local w = math.max(0.4, across * out(k))
		p.Size = Vector3.new(w, w, w)
		p.Transparency = 0.55 + 0.45 * k
	end, function()
		p:Destroy()
	end)
end

-- A streak of light from one place to another, thinning away.
function Effects.streak(from: Vector3, to: Vector3, colour: Color3, thick: number?, life: number?)
	local gap = to - from
	if gap.Magnitude < 0.5 then
		return
	end
	local w = thick or 1.4
	local p = Kit.block(home(), "Streak", Vector3.new(w, w, gap.Magnitude), CFrame.lookAt(from + gap / 2, to), colour, { material = Enum.Material.Neon, fade = 0.3, shadow = false })
	run(life or 0.35, function(k)
		local left = math.max(0.05, w * (1 - k))
		p.Size = Vector3.new(left, left, gap.Magnitude)
		p.Transparency = 0.3 + 0.7 * k
	end, function()
		p:Destroy()
	end)
end

-- Bits flying out: small bricks, tumbling and falling.
-- (They fall to the floor somebody's standing on, and bounce there, once.)
local FLOOR = 2.8
function Effects.bits(at: Vector3, colours: { Color3 }, count: number, speed: number, size: number?, life: number?)
	for k = 1, if Effects.calm then math.ceil(count / 3) else count do
		local s = (size or 0.5) * random:NextNumber(0.7, 1.3)
		local p = Kit.block(home(), "Bit", Vector3.new(s, s, s), CFrame.new(at), colours[(k - 1) % #colours + 1], { shadow = false, shine = 0.05 })
		local a, up = random:NextNumber(0, math.pi * 2), random:NextNumber(0.35, 1.1)
		local v = Vector3.new(math.cos(a), up, math.sin(a)) * speed * random:NextNumber(0.6, 1.1)
		local spin = Vector3.new(random:NextNumber(-9, 9), random:NextNumber(-9, 9), random:NextNumber(-9, 9))
		local long = (life or 0.7) * random:NextNumber(0.8, 1.2)
		local down = (v.Y + math.sqrt(v.Y * v.Y + 136 * FLOOR)) / 68
		local again = (68 * down - v.Y) * 0.42
		run(long, function(t)
			local s_ = t * long
			local high, far = v.Y * s_ - 34 * s_ * s_, s_
			if s_ > down then
				local x = s_ - down
				high, far = math.max(0, again * x - 34 * x * x) - FLOOR, down + x * 0.45
			end
			p.CFrame = CFrame.new(at + Vector3.new(v.X * far, high, v.Z * far)) * CFrame.Angles(spin.X * far, spin.Y * far, spin.Z * far)
			local size_ = math.max(0.02, s * (1 - t * t))
			p.Size = Vector3.new(size_, size_, size_)
		end, function()
			p:Destroy()
		end)
	end
end

-- Ribbons of silk, thrown out all round, that curl over and hang in the air as they fall. (Each is a
-- trail behind something too small to see.)
function Effects.silk(at: Vector3, colours: { Color3 }, count: number)
	for k = 1, if Effects.calm then math.ceil(count / 3) else count do
		local wide = random:NextNumber(0.22, 0.5)
		local p = Kit.block(home(), "Silk", Vector3.new(0.05, 0.05, 0.05), CFrame.new(at), Palette.White, { fade = 1, shadow = false })
		local ribbon = Instance.new("Trail")
		for side = -1, 1, 2 do
			local a = Instance.new("Attachment")
			a.Position = Vector3.new(0, side * wide / 2, 0)
			a.Parent = p
			if side < 0 then
				ribbon.Attachment0 = a
			else
				ribbon.Attachment1 = a
			end
		end
		local colour = colours[(k - 1) % #colours + 1]
		ribbon.Color = ColorSequence.new(Palette.shade(colour, 0.35), colour)
		ribbon.Lifetime = 0.55
		ribbon.LightEmission, ribbon.LightInfluence = 0.35, 0
		ribbon.Transparency = NumberSequence.new(0.05, 0.85)
		ribbon.WidthScale = NumberSequence.new(1, 0.1)
		ribbon.Parent = p
		local a, up = k * 2.4 + random:NextNumber(-0.3, 0.3), random:NextNumber(-0.1, 1.1)
		local way = Vector3.new(math.cos(a), up, math.sin(a)) * random:NextNumber(4, 7.5)
		local turn, lean = random:NextNumber(5, 8), random:NextNumber(0, math.pi * 2)
		local life = random:NextNumber(1.1, 1.7)
		run(life, function(t)
			local s = t * life
			-- (Out fast and stopped by the air at once; then down, round and round.)
			local far, curl = 1 - math.exp(-s * 5), math.min(1, s * 2) * 0.9
			p.CFrame = CFrame.new(at + way * far + Vector3.new(math.sin(s * turn + lean) * curl, -2.1 * s * s, math.cos(s * turn + lean) * curl)) * CFrame.Angles(lean + s * 3, a, 0)
		end, function()
			p:Destroy()
		end)
	end
end

-- Soft sparkles from one of Roblox's own particle pictures.
function Effects.sparkle(at: Vector3, colour: Color3, count: number, speed: number?, life: number?)
	local p = Kit.block(home(), "Sparkle", Vector3.new(0.5, 0.5, 0.5), CFrame.new(at), colour, { fade = 1, shadow = false })
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(colour, Palette.White)
	e.LightEmission = 0.8
	e.Lifetime = NumberRange.new((life or 0.8) * 0.6, life or 0.8)
	e.Speed = NumberRange.new((speed or 12) * 0.5, speed or 12)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Drag = 3
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) })
	e.Rate = 0
	e.Parent = p
	e:Emit(if Effects.calm then math.ceil(count / 3) else count)
	Debris:AddItem(p, (life or 0.8) + 0.3)
end

-- The view jumps in a touch as a hit lands. (Main puts it on top of the usual field of view.)
local punch = 0
function Effects.punch(strength: number)
	if not Effects.calm then
		punch = math.min(1, punch + strength)
	end
end
function Effects.punched(dt: number): number
	punch = math.max(0, punch - dt * 6)
	return punch * punch * 6
end

-- (How much of one gets through: less, from what's only going on round a battle. Views/ShowView.)
Effects.share = 1
function Effects.shake(strength: number)
	if not Effects.calm then
		shake = math.min(1.4, shake + strength * Effects.share)
	end
end

-- And on and on, dying away over so many seconds.
local rumble, rumbles, lasts = 0, 0, 1
function Effects.rumble(strength: number, seconds: number)
	if not Effects.calm then
		rumble, rumbles, lasts = math.min(1.4, strength * Effects.share), seconds, seconds
	end
end

-- The camera knocked a little one way, and straight back: along your swing as it lands, or away from
-- whoever just hit you.
local kick = Vector3.zero
function Effects.kick(way: Vector3, strength: number)
	if not Effects.calm then
		kick += way * strength
		if kick.Magnitude > 0.9 then
			kick = kick.Unit * 0.9
		end
	end
end

-- Hit: a red arrow on the ground round you, pointing at where it came from.
function Effects.from(root: BasePart, from: Vector3)
	local way = Vector3.new(from.X - root.CFrame.Position.X, 0, from.Z - root.CFrame.Position.Z)
	if way.Magnitude < 0.5 then
		return
	end
	way = way.Unit
	local arms = {}
	for _ = 1, 2 do
		table.insert(arms, Kit.block(home(), "From", Vector3.new(0.55, 0.14, 2.3), CFrame.new(), Palette.Red, { material = Enum.Material.Neon, shadow = false }))
	end
	run(0.75, function(k)
		local at = root.CFrame.Position + way * (3.6 + 0.8 * out(k)) - Vector3.new(0, 2.7, 0)
		for n, p in arms do
			local s = n * 2 - 3
			p.CFrame = CFrame.lookAt(at, at + way) * CFrame.new(s * 0.68, 0, 0) * CFrame.Angles(0, s * math.rad(42), 0)
			p.Transparency = 0.05 + 0.95 * k * k
		end
	end, function()
		for _, p in arms do
			p:Destroy()
		end
	end)
end

-- The last seconds: the light grows warmer and deeper, 0 to 1; and at zero, a flash.
local final: ColorCorrectionEffect? = nil
local grown, glare = 0, 0
function Effects.finale(much: number)
	grown = much
end
function Effects.flare()
	if Effects.may() then
		glare = if Effects.calm then 0 else 1
	end
end
local WARM = Color3.fromRGB(255, 232, 204)
-- HITS: how often the whole screen may change all at once, whoever's asking: three times in any second, never more.
-- (For everybody's eyes, and for some people a good deal more than that.) True: go on, then.
local FLASHES = 3
local flashes: { number } = {}
function Effects.may(): boolean
	local now = os.clock()
	while flashes[1] and now - flashes[1] >= 1 do
		table.remove(flashes, 1)
	end
	if #flashes >= FLASHES then
		return false
	end
	table.insert(flashes, now)
	return true
end
-- The biggest there is, like a page of a comic: for an instant no colour at all, hard black and white; then
-- all one colour; then the world again. (Once, never over and over; and only the colour with the calm setting.)
local BLOW = 0.55
local blow, blown = 0, Palette.White
local APART = 0.9 -- seconds from one of these to the next: two together are one
local blewAt = -math.huge
function Effects.impact(colour: Color3)
	local now = os.clock()
	if now - blewAt < APART or not Effects.may() then
		return
	end
	blewAt = now
	blow, blown = if Effects.calm then BLOW - 0.2 else BLOW, colour
end
-- The breath after something nobody will believe: for a third of a second the colour goes out of the
-- world and everything drawn in it all but stops. (Nobody's own legs, arms or view do: only what's drawn.)
local HUSH, CRAWL = 0.34, 0.12
local hush = 0
function Effects.hush(seconds: number?)
	hush = (seconds or HUSH) + 0.3
end
-- How fast what's drawn is moving: 1 as usual.
function Effects.slow(): number
	return if hush > 0.3 then CRAWL else 1
end
-- Somebody's up to no good: the lights go down (0 to 1), and come up again by themselves once it's 0.
local gloom, dim = 0, 0
local NIGHT = Color3.fromRGB(196, 200, 255)
function Effects.gloom(much: number)
	gloom = if Effects.calm then much * 0.4 else much
end
-- All of the lights out, or nearly (0 to 1), for as long as it's said to be (Views/PokeView).
local dark = 0
local OUT = Color3.fromRGB(104, 108, 184)
function Effects.dark(much: number)
	dark = if Effects.calm then much * 0.5 else much
end
-- And darker, in the colour of whatever a giant's about to do (0 to 1, for as long as it's said to be:
-- Views/SignatureView).
local storm, stormed = 0, Palette.White
function Effects.tint(much: number, colour: Color3?)
	storm = if Effects.calm then much * 0.4 else much
	stormed = colour or stormed
end
local function light(dt: number)
	glare = math.max(0, glare - dt * 2.4)
	hush = math.max(0, hush - dt)
	dim += math.clamp(gloom - dim, -dt * 3, dt * 6)
	local e = final
	blow = math.max(0, blow - dt)
	if grown <= 0 and glare <= 0 and hush <= 0 and dim <= 0 and dark <= 0 and storm <= 0 and blow <= 0 then
		if e and e.Enabled then
			e.Enabled = false
		end
		return
	end
	if not e then
		local new = Instance.new("ColorCorrectionEffect")
		new.Name = "FinalLight" -- (Views/Mood looks past it)
		new.Parent = Lighting
		final = new
		e = new
	end
	if e then
		e.Enabled = true
		e.Contrast = grown * 0.14 + dim * 0.2 + dark * 0.12
		-- (Out at once, and back over the time it takes to breathe in.)
		e.Saturation = grown * 0.16 - math.min(1, hush / 0.3) * 0.75
		e.TintColor = Palette.White:Lerp(WARM, grown):Lerp(NIGHT, dim):Lerp(OUT, dark)
		e.Brightness = glare * glare * 0.22 - dim * 0.13 - dark * 0.1
		if storm > 0 then
			e.TintColor = e.TintColor:Lerp(stormed:Lerp(Palette.White, 0.25), storm * 0.5)
			e.Brightness -= storm * 0.17
			e.Contrast += storm * 0.16
		end
		if blow > 0 then
			local t = BLOW - blow
			if t < 0.09 then
				e.Saturation, e.Contrast, e.Brightness = -1, 1.6, -0.08
			else
				local k = 1 - math.clamp((t - 0.09) / (BLOW - 0.09), 0, 1)
				k *= k
				e.TintColor = e.TintColor:Lerp(blown, 0.85 * k)
				e.Contrast += 0.5 * k
				e.Brightness += 0.14 * k
				e.Saturation += 0.4 * k
			end
		end
	end
end

-- Drops of water: flung further than bricks, round, and gone where they land.
local function drops(at: Vector3, count: number)
	for k = 1, if Effects.calm then math.ceil(count / 3) else count do
		local s = random:NextNumber(0.3, 0.62)
		local p = Kit.ball(home(), "Drop", s, CFrame.new(at), if k % 3 == 0 then Palette.White else Color3.fromRGB(122, 214, 232), { shadow = false, shine = 0.3 })
		local a = random:NextNumber(0, math.pi * 2)
		local v = Vector3.new(math.cos(a), random:NextNumber(0.7, 1.5), math.sin(a)) * random:NextNumber(11, 19)
		run(0.6, function(t)
			local s_ = t * 0.6
			p.CFrame = CFrame.new(at + v * s_ - Vector3.new(0, 44 * s_ * s_, 0))
			-- (Long while it's quick, the way drops are.)
			p.Size = Vector3.new(s, s * (1.5 - t * 0.6), s) * (1 - t * t * 0.9)
		end, function()
			p:Destroy()
		end)
	end
end
-- Feathers: out in a puff, and then they take their time.
local function feathers(at: Vector3, count: number)
	for _ = 1, if Effects.calm then math.ceil(count / 3) else count do
		local p = Kit.egg(home(), "Feather", Vector3.new(0.34, 0.07, 0.95), CFrame.new(at), Palette.White, { shadow = false })
		local a, spin, long = random:NextNumber(0, math.pi * 2), random:NextNumber(-3, 3), random:NextNumber(0.9, 1.4)
		local way = Vector3.new(math.cos(a), random:NextNumber(0.5, 1.2), math.sin(a)) * random:NextNumber(2.4, 4.2)
		run(long, function(t)
			local puff = out(math.min(1, t * 2.2))
			local sway = math.sin(t * 9 + a) * 0.5 * t
			p.CFrame = CFrame.new(at + way * puff + Vector3.new(sway, -3.4 * t * t, 0)) * CFrame.Angles(math.sin(t * 9 + a) * 0.6, a + spin * t, 0)
			p.Transparency = math.clamp((t - 0.7) / 0.3, 0, 1)
		end, function()
			p:Destroy()
		end)
	end
end
-- Gold bits, spinning as they fly. (To look at. There's no money in it.)
local function coins(at: Vector3, count: number)
	for k = 1, if Effects.calm then math.ceil(count / 3) else count do
		local p = Kit.cylinder(home(), "Coin", 0.62, 0.12, CFrame.new(at), if k % 3 == 0 then Palette.Yellow else Palette.Gold, { shadow = false, shine = 0.2 })
		local a = random:NextNumber(0, math.pi * 2)
		local v = Vector3.new(math.cos(a), random:NextNumber(0.9, 1.7), math.sin(a)) * random:NextNumber(9, 15)
		local spin = random:NextNumber(14, 26)
		run(0.8, function(t)
			local s_ = t * 0.8
			p.CFrame = CFrame.new(at + v * s_ - Vector3.new(0, 34 * s_ * s_, 0)) * CFrame.Angles(spin * s_, a, 0)
			p.Transparency = math.clamp((t - 0.75) / 0.25, 0, 1)
		end, function()
			p:Destroy()
		end)
	end
end
Effects.coins = coins
-- Something heavy shakes the dust out of the ground: puffs of it, rolling outward.
function Effects.dust(ground: Vector3, across: number)
	for k = 1, if Effects.calm then 2 else 5 do
		local a = k * 1.257 + random:NextNumber(0, 0.6)
		local way = Vector3.new(math.cos(a), 0, math.sin(a))
		local p = Kit.ball(home(), "Dust", 1, CFrame.new(ground), Palette.Cream, { fade = 0.25, shadow = false })
		run(0.42, function(t)
			local w = 0.7 + 1.5 * out(t)
			p.Size = Vector3.new(w, w * 0.7, w)
			p.CFrame = CFrame.new(ground + way * (across * 0.42 * out(t)) + Vector3.new(0, 0.35 + 0.5 * t, 0))
			p.Transparency = 0.25 + 0.75 * t
		end, function()
			p:Destroy()
		end)
	end
end

-- Where a blow met them: a few short rays flying out of the spot, facing whoever's looking. (They leave
-- the middle clear, so you can still see who it was.)
function Effects.burst(at: Vector3, colour: Color3, across: number, rays: number)
	local camera = Workspace.CurrentCamera
	local eye = if camera then camera.CFrame.Position else at + Vector3.new(0, 4, 10)
	local face = CFrame.lookAt(at, if (eye - at).Magnitude > 0.5 then eye else at + Vector3.new(0, 0, 1))
	local start = random:NextNumber(0, math.pi)
	for k = 1, rays do
		local a = start + (k + random:NextNumber(-0.18, 0.18)) * math.pi * 2 / rays
		local long = across * 0.5 * (if k % 2 == 0 then 0.7 else 1) * random:NextNumber(0.85, 1.1)
		local along = face * CFrame.Angles(0, 0, a)
		local p = Kit.egg(home(), "Ray", Vector3.new(0.5, 0.5, 0.3), along, if k % 2 == 0 then Palette.White else colour, { material = Enum.Material.Neon, shadow = false })
		run(0.22, function(t)
			local x = out(t)
			-- (From just outside them: the far end runs out, and the near end catches up with it.)
			local far, near = 1.1 + long * x, 1.1 + long * t * t
			p.Size = Vector3.new(0.62 * (1 - t) + 0.06, math.max(0.1, far - near) * 1.15, 0.3)
			p.CFrame = along * CFrame.new(0, (far + near) / 2, 0.6)
		end, function()
			p:Destroy()
		end)
	end
end

-- A firework, opening: a ball of sparks that hang there, and then fall.
function Effects.firework(at: Vector3, colour: Color3)
	Effects.dome(at, Palette.White, 9, 0.2)
	local count = if Effects.calm then 8 else 16
	for k = 1, count do
		-- (Evenly, all over a ball.)
		local y = 1 - (k - 0.5) / count * 2
		local r, a = math.sqrt(1 - y * y), k * 2.39996
		local way = Vector3.new(math.cos(a) * r, y, math.sin(a) * r)
		local p = Kit.block(home(), "Fire", Vector3.new(0.9, 0.9, 5), CFrame.lookAt(at, at + way), if k % 4 == 0 then Palette.White else colour, { material = Enum.Material.Neon, shadow = false })
		run(1.7, function(t)
			local spot = at + way * 32 * out(math.min(1, t * 1.5)) - Vector3.new(0, 26 * t * t, 0)
			local s = 1 - t
			p.Size = Vector3.new(1.1 * s + 0.05, 1.1 * s + 0.05, 5 * s * s + 0.2)
			p.CFrame = CFrame.lookAt(spot, spot + way - Vector3.new(0, t * 1.4, 0))
			p.Transparency = math.clamp((t - 0.6) / 0.4, 0, 1)
		end, function()
			p:Destroy()
		end)
	end
end

-- The very moment of it: white, and gone before you've seen it.
function Effects.spark(at: Vector3, across: number)
	local p = Kit.ball(home(), "Spark", 1, CFrame.new(at), Palette.White, { material = Enum.Material.Neon, shadow = false })
	local lamp = Instance.new("PointLight")
	lamp.Color, lamp.Range, lamp.Brightness = WARM, across * 1.6, 4
	lamp.Parent = p
	run(0.1, function(t)
		local w = across * (0.2 + 0.16 * t)
		p.Size = Vector3.new(w, w, w)
		p.Transparency = 0.1 + 0.9 * t * t
		lamp.Brightness = 4 * (1 - t)
	end, function()
		p:Destroy()
	end)
end

-- What a hit from each weapon looks like.
local HITS: { [string]: { words: { string }, colour: Color3, across: number, size: number, like: string? } } = {
	Bat = { words = { "BONK!", "THWACK!", "WHAM!" }, colour = Palette.Orange, across = 7, size = 30 },
	Squeaker = { words = { "SQUEAK!", "SQUIK!", "EEK!" }, colour = Palette.White, across = 4.5, size = 24 },
	Slap = { words = { "SLAP!", "SMACK!", "WHAPP!" }, colour = Palette.Yellow, across = 11, size = 38, like = "thud" },
	Glove = { words = { "POW!", "BIFF!", "BOING!" }, colour = Palette.Sky, across = 7, size = 32 },
	Moon = { words = { "SLASH!", "SWISH!", "SHING!" }, colour = Color3.fromRGB(176, 196, 255), across = 9, size = 36 },
	Storm = { words = { "KRAK!", "BOOM!", "THOOM!" }, colour = Color3.fromRGB(150, 206, 255), across = 13, size = 42, like = "thud" },
	Pillow = { words = { "FLOOF!", "POOF!", "FLUMP!" }, colour = Color3.fromRGB(196, 226, 255), across = 9, size = 32, like = "feathers" },
	Trout = { words = { "SPLAT!", "SLOSH!", "FISH!" }, colour = Color3.fromRGB(96, 214, 206), across = 8, size = 33, like = "drops" },
	Lolly = { words = { "WHACK!", "CRUNCH!", "SWEET!" }, colour = Color3.fromRGB(255, 134, 186), across = 8, size = 34 },
	Anchor = { words = { "KLONK!", "AHOY!", "THUNK!" }, colour = Color3.fromRGB(120, 170, 236), across = 12, size = 42, like = "thud" },
	Wand = { words = { "ZAP!", "TWINKLE!", "PING!" }, colour = Color3.fromRGB(255, 226, 120), across = 7, size = 30 },
	Scepter = { words = { "BOW!", "ROYAL!", "BASH!" }, colour = Color3.fromRGB(255, 200, 96), across = 10, size = 38 },
	Loot = { words = { "KA-CHING!", "CLINK!", "FWUMP!" }, colour = Palette.Gold, across = 9, size = 34, like = "coins" },
	Pan = { words = { "CLANG!", "DONG!", "BONG!" }, colour = Palette.Red, across = 10, size = 40, like = "thud" },
}
Effects.hits = HITS
-- `drawn`: Fx/Blows is drawing it. There's only the word, then, and what flies off.
function Effects.hit(weapon: string, at: Vector3, close: boolean, drawn: boolean?)
	local h = HITS[weapon] or HITS.Bat
	-- (A word for the big ones, and now and then: the blow itself says the rest.)
	if h.like == "thud" or random:NextNumber() < 0.28 then
		Effects.word(h.words[random:NextInteger(1, #h.words)], at + Vector3.new(0, 2.6, 0), h.colour, h.size)
	end
	if not drawn then
		Effects.spark(at, h.across)
		Effects.burst(at, h.colour, h.across, if close and not Effects.calm then 7 else 5)
	end
	local many = if close then 7 else 3
	if h.like == "drops" then
		drops(at, many)
	elseif h.like == "feathers" then
		feathers(at, many)
	elseif h.like == "coins" then
		coins(at, many + 2)
	else
		if not drawn then
			Effects.bits(at, { h.colour, Palette.White, Palette.shade(h.colour, 0.35) }, if h.like == "thud" then 3 elseif close then 6 else 3, 20, 0.42, 0.85)
		end
		if h.like == "thud" and close then
			Effects.dust(at - Vector3.new(0, 2.7, 0), h.across)
		end
	end
end

function Effects.step(camera: Camera?, dt: number)
	local now = os.clock()
	clock += dt * Effects.slow()
	for i = #live, 1, -1 do
		local e = live[i]
		local t = (clock - e.born) / e.life
		if t >= 1 then
			table.remove(live, i)
			e.done()
		else
			e.step(t)
		end
	end
	if rumbles > 0 then
		rumbles -= dt
		shake = math.max(shake, rumble * math.clamp(rumbles / lasts, 0, 1))
	end
	if camera and shake > 0.01 then
		-- (A quick smooth sway, side to side and up and down: never a roll, so the ground stays level.)
		local s = shake * shake * 0.7
		camera.CFrame *= CFrame.new(math.noise(now * 17, 3.7) * s, math.noise(9.1, now * 19) * s, 0)
	end
	shake = math.max(0, shake - dt * 4)
	if camera and kick.Magnitude > 0.01 then
		camera.CFrame += kick
	end
	kick *= math.exp(-dt * 13)
	light(dt)
end

return Effects
