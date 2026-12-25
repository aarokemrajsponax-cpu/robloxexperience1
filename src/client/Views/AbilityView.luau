--!strict
-- What abilities look like while they last: a bubble round whoever is shielded, bands of light round
-- an iron grip, a faded fighter and the copy that runs on without them, and the helper robots.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Helper = require(ReplicatedStorage.Shared.Models.Helper)
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Room = require(ReplicatedStorage.Shared.Room)
local Rig = require(script.Parent.Rig)

local AbilityView = {}

type Bot = { model: Model, rig: Rig.Rig, at: Vector3, look: Vector3, seen: number, bonk: number, born: number }
type Copy = { model: Model, root: BasePart, at: Vector3, look: Vector3, ends: number, high: number, cocoon: Model? }

local bubbles: { [Model]: { model: Model, root: BasePart, born: number } } = {}
local bands: { [Model]: { model: Model, root: BasePart } } = {}
local bots: { [Instance]: Bot } = {}
local faded: { [Instance]: number } = {}
AbilityView.copies = {} :: { Copy }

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
function AbilityView.bonk(owner: string)
	for marker, b in bots do
		if marker.Name == owner then
			b.bonk = 1
		end
	end
end
function AbilityView.helperOf(owner: string): Vector3?
	for marker, b in bots do
		if marker.Name == owner then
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
	for _, m in fighters do
		local root = rootOf(m)
		if not root then
			continue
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
	for marker, b in bots do
		if not table.find(markers, marker) then
			popped("Helper", b.at)
			b.model:Destroy()
			bots[marker] = nil
		end
	end
	for _, marker in markers do
		do
			local b = bots[marker]
			local to = marker.CFrame.Position + Vector3.new(0, 2.6, 0)
			if not b then
				local built = Helper.build(CFrame.new(), nil)
				local rig = Rig.bind(built.model, built.core, {
					spin = { base = CFrame.new(0, 1.7, 0), parts = built.spin },
					left = { base = CFrame.new(-1, -0.35, 0), parts = built.left },
					right = { base = CFrame.new(1, -0.35, 0), parts = built.right },
				})
				built.model.Parent = stage()
				b = { model = built.model, rig = rig, at = to, look = marker.CFrame.LookVector, seen = now, bonk = 0, born = now }
				bots[marker] = b
				popped("Helper", to)
			end
			b.at = b.at:Lerp(to, math.min(1, dt * 9))
			b.look = b.look:Lerp(marker.CFrame.LookVector, math.min(1, dt * 9))
			b.bonk = math.max(0, b.bonk - dt * 3.5)
			local at = b.at + Vector3.new(0, math.sin(now * 5) * 0.25, 0)
			local punch = math.sin(b.bonk * math.pi)
			if b.look.Magnitude > 0.05 then
				b.rig.root.CFrame = CFrame.lookAt(at, at + b.look) * CFrame.Angles(-0.12 - punch * 0.4, 0, math.sin(now * 3) * 0.06)
			end
			Rig.turn(b.rig, "spin", CFrame.Angles(0, now * 26, 0))
			Rig.turn(b.rig, "right", CFrame.new(0, 0, -punch * 1.6))
			Rig.turn(b.rig, "left", CFrame.new(0, 0, punch * 0.5))
		end
	end
end

-- Everything put away (home again, or a round over).
function AbilityView.clear()
	for _, set in { bubbles, bands } :: { any } do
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
