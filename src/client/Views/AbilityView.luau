--!strict
-- What abilities look like while they last: a bubble round whoever is shielded, bands of light round
-- an iron grip, a faded fighter and the copy that runs on without them, the helper robots and
-- bodyguards, honey on the floor (and round the feet of whoever stepped in it), a comet coming down; and the ice or the glitching round whoever a hacker power has caught.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Guard = require(ReplicatedStorage.Shared.Models.Guard)
local Helper = require(ReplicatedStorage.Shared.Models.Helper)
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Room = require(ReplicatedStorage.Shared.Room)
local Rig = require(script.Parent.Rig)

local AbilityView = {}

type Bot = { kind: string, owner: string, model: Model, rig: Rig.Rig, at: Vector3, look: Vector3, seen: number, bonk: number, born: number }
type Copy = { model: Model, root: BasePart, at: Vector3, look: Vector3, ends: number, high: number, cocoon: Model? }

local bubbles: { [Model]: { model: Model, root: BasePart, born: number } } = {}
local bands: { [Model]: { model: Model, root: BasePart } } = {}
local ices: { [Model]: { model: Model, root: BasePart, born: number } } = {}
local glitches: { [Model]: { bits: { BasePart }, at: number } } = {}
local stuck: { [Model]: { model: Model, root: BasePart } } = {}
local traps: { [Instance]: { model: Model, owner: string, at: Vector3, born: number } } = {}
type Comet = { model: Model, root: BasePart, ring: { BasePart }, at: Vector3, born: number, lands: number }
local comets: { Comet } = {}
local bots: { [Instance]: Bot } = {}
local faded: { [Instance]: number } = {}
AbilityView.copies = {} :: { Copy }

local random = Random.new()
-- Where the robot's propeller and mitts turn. (The knight's are in its own file.)
local HELPER = { spin = CFrame.new(0, 1.7, 0), left = CFrame.new(-1, -0.35, 0), right = CFrame.new(1, -0.35, 0) }

local folder: Folder? = nil
local function stage(): Folder
	local f = folder
	if f and f.Parent then
		return f
	end
	local new = Instance.new("Folder")
	new.Name = "AbilityModels"
	new.Parent = Workspace
	folder = new
	return new
end

local function rootOf(model: Instance): BasePart?
	local r = model:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end
local function on(model: Model, name: string, serverNow: number): boolean
	local ends = model:GetAttribute(name)
	return type(ends) == "number" and ends > serverNow
end

local function bubble(): (Model, BasePart)
	local m = Kit.model(nil, "Bubble")
	local core = Kit.ball(m, "Skin", 8.6, CFrame.new(), Palette.Sky, { material = Enum.Material.ForceField, fade = 0.1, shadow = false })
	Kit.ball(m, "Inside", 8.3, CFrame.new(), Palette.shade(Palette.Sky, 0.3), { fade = 0.8, shine = 0.1, shadow = false })
	Kit.egg(m, "Glint", Vector3.new(1.3, 2.2, 0.4), CFrame.new(-1.7, 2.3, -3.1) * CFrame.Angles(0.5, 0.5, -0.5), Palette.White, { fade = 0.35, shadow = false })
	return m, core
end
local function gripBands(): (Model, BasePart)
	local m = Kit.model(nil, "Bands")
	local core = Kit.block(m, "Core", Vector3.new(0.2, 0.2, 0.2), CFrame.new(), Palette.Orange, { fade = 1, shadow = false })
	for k, y in { -1.1, 1.1 } do
		Kit.ring(m, "Band", 5.2, 0.24, 0.4, CFrame.new(0, y, 0) * CFrame.Angles(0, k, 0), { Palette.Orange, Palette.Yellow }, 12, { material = Enum.Material.Neon, fade = 0.15, shadow = false })
	end
	return m, core
end

-- A block of ice, frozen where it grew: clear in the middle, with spikes round its foot.
local ICE, PALE = Color3.fromRGB(150, 214, 255), Color3.fromRGB(226, 246, 255)
function AbilityView.ice(at: CFrame): (Model, BasePart)
	local m = Kit.model(nil, "Ice")
	local core = Kit.block(m, "Block", Vector3.new(4.2, 6.2, 3.6), at * CFrame.Angles(0, 0.2, 0.03), ICE, { material = Enum.Material.Glass, fade = 0.45, shine = 0.12, shadow = false })
	Kit.block(m, "Block", Vector3.new(3.6, 5.4, 4.3), at * CFrame.new(0, -0.3, 0) * CFrame.Angles(0, 0.9, -0.05), PALE, { material = Enum.Material.Glass, fade = 0.6, shine = 0.12, shadow = false })
	for k = 0, 6 do
		local turn = k / 7 * math.pi * 2
		local tall = 1.6 + (k * 5 % 4) * 0.5
		Kit.egg(m, "Spike", Vector3.new(0.8, tall * 1.7, 0.8), at * CFrame.new(math.sin(turn) * 2.3, -3 + tall * 0.3, math.cos(turn) * 2.1) * CFrame.Angles(math.cos(turn) * 0.5, 0, -math.sin(turn) * 0.5), if k % 2 == 0 then PALE else ICE, { material = Enum.Material.Glass, fade = 0.2, shine = 0.15, shadow = false })
	end
	Kit.egg(m, "Glint", Vector3.new(0.3, 2.2, 0.2), at * CFrame.new(-1.2, 1.1, -1.95) * CFrame.Angles(0, 0.2, 0.2), Palette.White, { fade = 0.2, shadow = false })
	return m, core
end

local HONEY, AMBER = Color3.fromRGB(255, 186, 48), Color3.fromRGB(226, 130, 22)
-- A pool of honey: a rim, a shine on it, and drips that have run out further than the rest. The owner's has
-- a pale ring round it, so they know it from a rival's.
function AbilityView.honey(at: Vector3, mine: boolean): Model
	local m = Kit.model(nil, "Honey")
	local reach = Config.Abilities.Trap.reach or 4
	local flat = CFrame.new(at + Vector3.new(0, 0.1, 0))
	Kit.cylinder(m, "Pool", reach * 1.7, 0.16, flat, AMBER, { shine = 0.1, shadow = false })
	Kit.cylinder(m, "Top", reach * 1.46, 0.24, flat, HONEY, { shine = 0.18, shadow = false })
	for k = 0, 8 do
		local a = k / 9 * math.pi * 2
		local out = reach * (0.8 + (k * 7 % 5) * 0.05)
		Kit.egg(m, "Drip", Vector3.new(1.5 + k % 3 * 0.4, 0.34, 1.9), flat * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -out), if k % 2 == 0 then HONEY else AMBER, { shine = 0.18, shadow = false })
	end
	for k, p in { { 0.9, -0.6, 0.9 }, { -1.1, 0.5, 0.6 }, { 0.2, 1.3, 0.5 } } do
		Kit.ball(m, "Bubble", p[3], flat * CFrame.new(p[1], 0.16, p[2]), if k == 1 then Color3.fromRGB(255, 226, 130) else HONEY, { shine = 0.25, fade = 0.15, shadow = false })
	end
	Kit.egg(m, "Glint", Vector3.new(1.8, 0.1, 0.5), flat * CFrame.new(-0.7, 0.2, -1.1) * CFrame.Angles(0, 0.5, 0), Palette.White, { material = Enum.Material.Neon, fade = 0.35, shadow = false })
	if mine then
		Kit.ring(m, "Mine", reach * 2, 0.16, 0.12, flat, { Color3.fromRGB(255, 236, 170) }, 18, { material = Enum.Material.Neon, fade = 0.3, shadow = false })
	end
	return m
end
local function boots(): (Model, BasePart)
	local m = Kit.model(nil, "Stuck")
	local core = Kit.cylinder(m, "Pool", 4.4, 0.3, CFrame.new(0, 0.1, 0), HONEY, { shine = 0.18, fade = 0.05, shadow = false })
	for k = 0, 6 do
		local a = k / 7 * math.pi * 2
		Kit.egg(m, "Strand", Vector3.new(0.5, 2 + k % 3 * 0.5, 0.5), CFrame.Angles(0, a, 0) * CFrame.new(0, 0.8, -1.25) * CFrame.Angles(0.42, 0, 0), if k % 2 == 0 then HONEY else AMBER, { shine = 0.18, fade = 0.1, shadow = false })
	end
	return m, core
end

-- A comet: a burning rock with a long tail, and where it's going to land marked out on the ground.
function AbilityView.comet(at: Vector3, now: number, wait: number)
	local m = Kit.model(nil, "Comet")
	local root = Kit.ball(m, "Rock", 3.4, CFrame.new(), Color3.fromRGB(94, 58, 62), { shadow = false })
	Kit.ball(m, "Fire", 4.4, CFrame.new(0, 0.5, 0), Palette.Orange, { material = Enum.Material.Neon, fade = 0.45, shadow = false })
	Kit.ball(m, "Heart", 2.6, CFrame.new(0, -0.7, 0), Color3.fromRGB(255, 232, 150), { material = Enum.Material.Neon, fade = 0.1, shadow = false })
	for k = 0, 4 do
		Kit.egg(m, "Tail", Vector3.new(3.4 - k * 0.6, 7, 3.4 - k * 0.6), CFrame.new(math.sin(k * 2) * 0.4, 3.4 + k * 3, math.cos(k * 2) * 0.4), if k < 2 then Color3.fromRGB(255, 214, 110) elseif k < 4 then Palette.Orange else Palette.Red, { material = Enum.Material.Neon, fade = 0.35 + k * 0.12, shadow = false })
	end
	for k = 0, 5 do
		local a = k / 6 * math.pi * 2
		Kit.block(m, "Chip", Vector3.new(0.7, 0.7, 0.7), CFrame.new(math.sin(a) * 1.7, math.cos(a * 2) * 0.8, math.cos(a) * 1.7) * CFrame.Angles(a, a, 0), Color3.fromRGB(70, 44, 52), { shadow = false })
	end
	Rig.bind(m, root, nil)
	m.Parent = stage()
	local wide = (Config.Abilities.Comet.wide or 9) * 2
	local ring = Kit.ring(stage(), "CometMark", wide, 0.5, 0.16, CFrame.new(at + Vector3.new(0, 0.2, 0)), { Palette.Orange }, 24, { material = Enum.Material.Neon, fade = 0.1, shadow = false })
	table.insert(ring, Kit.cylinder(stage(), "CometMark", wide, 0.12, CFrame.new(at + Vector3.new(0, 0.12, 0)), Palette.Red, { material = Enum.Material.Neon, fade = 0.75, shadow = false }) :: any)
	table.insert(comets, { model = m, root = root :: BasePart, ring = ring :: any, at = at, born = now, lands = now + wait })
end
local FROM = Vector3.new(-26, 74, -18)
local function fall(now: number)
	for k = #comets, 1, -1 do
		local c = comets[k]
		local t = (now - c.born) / (c.lands - c.born)
		if t >= 1 then
			c.model:Destroy()
			for _, p in c.ring do
				p:Destroy()
			end
			table.remove(comets, k)
		else
			local at = c.at + FROM * (1 - t * t)
			c.root.CFrame = CFrame.lookAt(at, at + Vector3.new(0, 0, -1), FROM.Unit) * CFrame.Angles(0, now * 7, 0)
			-- (The mark fills in as it comes, and blinks at the last.)
			c.ring[#c.ring].Transparency = 0.8 - t * 0.35 + (if t > 0.7 then math.sin(now * 40) * 0.12 else 0)
		end
	end
end

-- Shows or hides everything a model is made of, on this screen only.
local function fade(model: Instance, by: number)
	if by == 0 and not faded[model] then
		return
	end
	if by == 0 then
		faded[model] = nil
	else
		faded[model] = by
	end
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.LocalTransparencyModifier = by
		elseif p:IsA("Trail") then
			p.Enabled = by == 0
		elseif p:IsA("ParticleEmitter") then
			p.Enabled = by == 0
		end
	end
end

-- A copy of a fighter (and of what they're carrying), left running on the way they were going.
function AbilityView.copy(model: Model, cocoon: Model?, at: Vector3, look: Vector3, now: number)
	local root = rootOf(model)
	if not root then
		return
	end
	local could = model.Archivable
	model.Archivable = true
	local new = model:Clone()
	model.Archivable = could
	local body = new and rootOf(new)
	if not new or not body then
		return
	end
	new.Name = "Copy"
	for _, d in new:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("Sound") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.CanCollide, d.CanTouch, d.CanQuery = false, false, false
			d.LocalTransparencyModifier = 0
		end
	end
	body.Anchored = true
	new.Parent = stage()
	local carried: Model? = nil
	if cocoon then
		carried = cocoon:Clone()
		if carried then
			carried.Parent = stage()
		end
	end
	table.insert(AbilityView.copies, {
		model = new,
		root = body,
		at = at,
		look = look,
		ends = now + (Config.Abilities.Decoy.time or 3),
		high = math.clamp(root.CFrame.Position.Y - at.Y, 1, 6),
		cocoon = carried,
	})
end

-- A helper has hit somebody.
function AbilityView.bonk(owner: string, kind: string?)
	for _, b in bots do
		if b.owner == owner and b.kind == (kind or "Helper") then
			b.bonk = 1
		end
	end
end
function AbilityView.helperOf(owner: string): Vector3?
	for _, b in bots do
		if b.owner == owner then
			return b.at
		end
	end
	return nil
end

-- `final`: the last ten seconds, when every cocoon is marked and nobody can hide with one. `popped`
-- is told where a bubble or a copy has just gone.
function AbilityView.step(now: number, dt: number, serverNow: number, me: string, fighters: { Model }, final: boolean, cocoonOf: (Model) -> Model?, popped: (string, Vector3) -> ())
	local here: { [Model]: boolean } = {}
	for _, m in fighters do
		here[m] = true
	end
	for m, b in bubbles do
		if not here[m] or not on(m, "Shield", serverNow) then
			local at = b.root.CFrame.Position
			b.model:Destroy()
			bubbles[m] = nil
			popped("Shield", at)
		end
	end
	for m, b in bands do
		if not here[m] or not on(m, "Grip", serverNow) then
			b.model:Destroy()
			bands[m] = nil
		end
	end
	for m, s in stuck do
		if not here[m] or not on(m, "Stuck", serverNow) then
			s.model:Destroy()
			stuck[m] = nil
		end
	end
	fall(now)
	for m, i in ices do
		if not here[m] or not on(m, "Freeze", serverNow) then
			local at = i.root.CFrame.Position
			i.model:Destroy()
			ices[m] = nil
			popped("Freeze", at)
		end
	end
	for m, g in glitches do
		if not here[m] or not on(m, "Glitch", serverNow) then
			for _, p in g.bits do
				p:Destroy()
			end
			glitches[m] = nil
		end
	end
	for _, m in fighters do
		local root = rootOf(m)
		if not root then
			continue
		end
		if on(m, "Freeze", serverNow) then
			local i = ices[m]
			if not i then
				local model, core = AbilityView.ice(CFrame.new())
				Rig.bind(model, core, nil)
				model.Parent = stage()
				i = { model = model, root = core, born = now }
				ices[m] = i
			end
			-- (It shakes, a moment before it gives.)
			local left = (m:GetAttribute("Freeze") :: number) - serverNow
			local shiver = if left < 0.6 then math.sin(now * 60) * 0.05 else 0
			i.root.CFrame = CFrame.new(root.CFrame.Position + Vector3.new(shiver, 0.3, 0)) * CFrame.Angles(0, 0.2, 0.03 + shiver)
		end
		if on(m, "Glitch", serverNow) then
			-- (Squares of light that are never where they were.)
			local g = glitches[m]
			if not g then
				local new = { bits = {} :: { BasePart }, at = -1 }
				g = new
				for k = 1, 8 do
					table.insert(new.bits, Kit.block(stage(), "Glitch", Vector3.new(1, 0.3, 0.3), root.CFrame, if k % 3 == 0 then Palette.White elseif k % 3 == 1 then Palette.Violet else Color3.fromRGB(110, 236, 226), { material = Enum.Material.Neon, fade = 0.15, shadow = false }))
				end
				glitches[m] = new
			end
			if now >= g.at then
				g.at = now + 0.07
				for _, p in g.bits do
					p.Size = Vector3.new(random:NextNumber(0.5, 2.6), random:NextNumber(0.14, 0.42), 0.2)
					p.CFrame = CFrame.new(root.CFrame.Position + Vector3.new(random:NextNumber(-1.8, 1.8), random:NextNumber(-2.6, 2.6), random:NextNumber(-1.4, 1.4))) * CFrame.Angles(0, random:NextNumber(0, 3), 0)
				end
			end
		end
		if on(m, "Shield", serverNow) then
			local b = bubbles[m]
			if not b then
				local model, core = bubble()
				Rig.bind(model, core, nil)
				model.Parent = stage()
				b = { model = model, root = core, born = now }
				bubbles[m] = b
			end
			b.root.CFrame = CFrame.new(root.CFrame.Position + Vector3.new(0, 0.4, 0)) * CFrame.Angles(math.sin(now * 1.7) * 0.1, now * 0.6, math.sin(now * 2.3) * 0.1)
		end
		if on(m, "Stuck", serverNow) then
			local s = stuck[m]
			if not s then
				local model, core = boots()
				Rig.bind(model, core, nil)
				model.Parent = stage()
				s = { model = model, root = core }
				stuck[m] = s
			end
			local foot = root.CFrame.Position
			s.root.CFrame = CFrame.new(foot.X, (Room.ground(foot.X, foot.Z)) + 0.15, foot.Z) * CFrame.Angles(0, 0, math.rad(90))
			if math.abs(s.root.CFrame.Position.Y - foot.Y) > 7 then
				s.root.CFrame = CFrame.new(foot - Vector3.new(0, 2.8, 0)) * CFrame.Angles(0, 0, math.rad(90))
			end
		end
		if on(m, "Grip", serverNow) then
			local b = bands[m]
			if not b then
				local model, core = gripBands()
				Rig.bind(model, core, nil)
				model.Parent = stage()
				b = { model = model, root = core }
				bands[m] = b
			end
			-- (Round the cocoon if they have one, or round themselves.)
			local up = if m:GetAttribute("Holding") ~= nil then 5.4 else 0.2
			b.root.CFrame = CFrame.new(root.CFrame.Position + Vector3.new(0, up, 0)) * CFrame.Angles(0, now * 4, 0)
		end
		local hidden = on(m, "Decoy", serverNow)
		local mine = m:GetAttribute("Fighter") == me
		fade(m, if hidden then (if mine then 0.6 else 0.94) else 0)
		local cocoon = cocoonOf(m)
		if cocoon then
			fade(cocoon, if hidden and not final then (if mine then 0.6 else 0.94) else 0)
		end
	end
	for model in faded do
		if not model.Parent then
			faded[model] = nil
		end
	end

	for k = #AbilityView.copies, 1, -1 do
		local c = AbilityView.copies[k]
		if now >= c.ends then
			popped("Decoy", c.root.CFrame.Position)
			c.model:Destroy()
			if c.cocoon then
				c.cocoon:Destroy()
			end
			table.remove(AbilityView.copies, k)
		else
			local x, z = c.at.X + c.look.X * 16 * dt, c.at.Z + c.look.Z * 16 * dt
			local y, shut = Room.ground(x, z)
			if not shut and math.abs(y - c.at.Y) < 5 then
				c.at = Vector3.new(x, y, z)
			end
			local at = c.at + Vector3.new(0, c.high, 0)
			c.root.CFrame = CFrame.lookAt(at, at + c.look)
			local carried = c.cocoon
			if carried and carried.PrimaryPart then
				carried.PrimaryPart.CFrame = c.root.CFrame * CFrame.new(0, 5.4, 0)
			end
		end
	end

	-- The helpers: the server moves a marker ten times a second; the robot glides after it.
	-- (In Vespera's Domain its marker is among hers.)
	local markers = {}
	for _, name in { "Helpers", "Court" } do
		local folder = Workspace:FindFirstChild(name)
		for _, marker in if folder then folder:GetChildren() else {} do
			if marker:IsA("BasePart") and (name == "Helpers" or string.sub(marker.Name, 1, 6) == "Helper") then
				table.insert(markers, marker)
			end
		end
	end
	for marker, t in traps do
		if not table.find(markers, marker) then
			popped("Trap", t.at)
			t.model:Destroy()
			traps[marker] = nil
		end
	end
	for marker, b in bots do
		if not table.find(markers, marker) then
			popped(b.kind, b.at)
			b.model:Destroy()
			bots[marker] = nil
		end
	end
	for _, marker in markers do
		if marker:GetAttribute("Kind") == "Trap" then
			if not traps[marker] then
				local owner, at = tostring(marker:GetAttribute("Owner")), marker.CFrame.Position
				local model = AbilityView.honey(at, owner == me)
				model.Parent = stage()
				traps[marker] = { model = model, owner = owner, at = at, born = now }
			end
		else
			local b = bots[marker]
			local to = marker.CFrame.Position + Vector3.new(0, 2.6, 0)
			if not b then
				local kind = if marker:GetAttribute("Kind") == "Guard" then "Guard" else "Helper"
				local owner = marker:GetAttribute("Owner")
				local built = if kind == "Guard" then Guard.build(CFrame.new(), nil) else Helper.build(CFrame.new(), nil)
				local J = if kind == "Guard" then Guard.JOINTS else HELPER
				local rig = Rig.bind(built.model, built.core, {
					spin = { base = J.spin, parts = built.spin },
					left = { base = J.left, parts = built.left },
					right = { base = J.right, parts = built.right },
				})
				built.model.Parent = stage()
				b = { kind = kind, owner = if type(owner) == "string" then owner else marker.Name, model = built.model, rig = rig, at = to, look = marker.CFrame.LookVector, seen = now, bonk = 0, born = now }
				bots[marker] = b
				popped(kind, to)
			end
			b.at = b.at:Lerp(to, math.min(1, dt * 9))
			b.look = b.look:Lerp(marker.CFrame.LookVector, math.min(1, dt * 9))
			b.bonk = math.max(0, b.bonk - dt * 3.5)
			local at = b.at + Vector3.new(0, math.sin(now * 5) * 0.25, 0)
			local punch = math.sin(b.bonk * math.pi)
			if b.look.Magnitude > 0.05 then
				b.rig.root.CFrame = CFrame.lookAt(at, at + b.look) * CFrame.Angles(-0.12 - punch * 0.4, 0, math.sin(now * 3) * 0.06)
			end
			if b.kind == "Guard" then
				-- (Up, and down hard; the shield comes across.)
				local cut = if b.bonk > 0.6 then (1 - b.bonk) / 0.4 * 1.5 elseif b.bonk > 0 then 1.5 - (0.6 - b.bonk) / 0.6 * 1.5 - punch * 1.7 else 0
				Rig.turn(b.rig, "spin", CFrame.Angles(0, now * 2.4, 0))
				Rig.turn(b.rig, "right", CFrame.Angles(cut + math.sin(now * 2) * 0.05, 0, 0))
				Rig.turn(b.rig, "left", CFrame.Angles(math.sin(now * 2 + 1) * 0.05 + punch * 0.4, -punch * 0.3, 0))
			else
				Rig.turn(b.rig, "spin", CFrame.Angles(0, now * 26, 0))
				Rig.turn(b.rig, "right", CFrame.new(0, 0, -punch * 1.6))
				Rig.turn(b.rig, "left", CFrame.new(0, 0, punch * 0.5))
			end
		end
	end
end

-- Everything put away (home again, or a round over).
function AbilityView.clear()
	for m, g in glitches do
		for _, p in g.bits do
			p:Destroy()
		end
		glitches[m] = nil
	end
	for marker, t in traps do
		t.model:Destroy()
		traps[marker] = nil
	end
	for _, c in comets do
		c.model:Destroy()
		for _, p in c.ring do
			p:Destroy()
		end
	end
	table.clear(comets)
	for _, set in { bubbles, bands, ices, stuck } :: { any } do
		for m, b in set do
			b.model:Destroy()
			set[m] = nil
		end
	end
	for marker, b in bots do
		b.model:Destroy()
		bots[marker] = nil
	end
	for _, c in AbilityView.copies do
		c.model:Destroy()
		if c.cocoon then
			c.cocoon:Destroy()
		end
	end
	table.clear(AbilityView.copies)
	for model in faded do
		fade(model, 0)
	end
end

return AbilityView
