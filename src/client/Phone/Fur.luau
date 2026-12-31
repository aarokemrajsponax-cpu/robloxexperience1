--!strict
-- Fur: every hair of it a hair of its own, grown where a ray from outside lands on a pet's coat, in the colour
-- of what it landed on. Phone/Cuddle strokes it; Phone/Clips only has it there for the photo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Set = require(script.Parent.Set)

local Fur = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local cos, sin = math.cos, math.sin
local SOFT: Kit.Look = { shadow = false }

export type Hair = { part: BasePart, on: BasePart, rest: CFrame, long: number, lift: number, side: number, up: number, vs: number, vu: number, ruffle: number }
-- (`on`: what it's really on, when `part` is only a note of where that stood.)
export type Feel = { part: BasePart, joint: string, on: BasePart? }

-- (No fur on these: scales, skin, shell, light.)
Fur.BARE = { whale = true, kraken = true, manta = true, jelly = true, axolotl = true, dragon = true, glacier = true, turtle = true, qilin = true, piglet = true } :: { [string]: boolean }
-- What fur grows on, by the name of the part.
local FURRY: { [string]: boolean } = { Head = true, Cheeks = true, Body = true, Belly = true, Breast = true, Shoulder = true, Mask = true, Patch = true, Stripe = true, Spot = true, Neck = true, Down = true, Ruff = true, Wool = true, Mane = true }

-- Everything on it is an egg of some sort: where a ray first meets one, and which way that faces.
local function meet(p: BasePart, from: Vector3, way: Vector3): (number?, Vector3?)
	local cf, size = p.CFrame, p.Size
	-- (Most of them it goes nowhere near.)
	local to = cf.Position - from
	local along = to:Dot(way)
	if to:Dot(to) - along * along > size:Dot(size) / 4 then
		return nil, nil
	end
	local r = size / 2
	local o, d = cf:PointToObjectSpace(from) / r, cf:VectorToObjectSpace(way) / r
	local a, b, c = d:Dot(d), 2 * o:Dot(d), o:Dot(o) - 1
	local under = b * b - 4 * a * c
	if under < 0 then
		return nil, nil
	end
	local t = (-b - math.sqrt(under)) / (2 * a)
	if t < 0 then
		return nil, nil
	end
	local at = o + d * t
	return t, cf:VectorToWorldSpace(at / r).Unit
end
function Fur.cast(list: { Feel }, from: Vector3, way: Vector3): (Feel?, Vector3, Vector3)
	local best, found, normal = math.huge, nil :: Feel?, V(0, 1, 0)
	for _, f in list do
		if f.part.Transparency < 0.5 then
			local t, n = meet(f.part, from, way)
			if t and n and t < best then
				best, found, normal = t, f, n
			end
		end
	end
	return found, if found then from + way * best else from, normal
end
-- `feels`: what there is of it to grow on. It has to be standing at the middle of the world, facing -Z.
-- `rest`: called every so often, for whoever would rather not do it all at once. `into`: where they go.
function Fur.grow(world: Instance, p: Set.Puppet, feels: { Feel }, id: string, many: number, size: number, rest_: (() -> ())?, into: { Hair }?): { Hair }
	local hairs: { Hair } = into or {}
	if Fur.BARE[id] then
		return hairs
	end
	local root = p.view.rig.root.CFrame
	local neck = p.view.neck or CF(0, 1.9 * size, 0)
	local face = (root * neck).Position + V(0, -0.25, -1.1) * size
	local bird = false
	for _, f in feels do
		bird = bird or f.part.Name == "Beak" or f.part.Name == "Bill"
	end
	local random = Random.new(7)
	-- (Nothing hangs in its eyes, or over its nose.)
	Set.shut(p, 0)
	local keep: { { at: Vector3, r: Vector3 } } = {}
	local eyes = p.eyes
	if eyes then
		for _, e in eyes.parts do
			if e.part.Name == "Eye" then
				table.insert(keep, { at = (root * eyes.weld.C0 * CF(e.mid)).Position, r = V(e.size.X * 0.62, e.size.Y * 0.6, 1) })
			end
		end
	end
	for _, d in p.view.model:GetDescendants() do
		if d:IsA("BasePart") and (d.Name == "Nose" or d.Name == "Blush" or d.Name == "Brow" or d.Name == "Tongue" or d.Name == "Beak") then
			table.insert(keep, { at = d.CFrame.Position, r = V(d.Size.X * 0.6, d.Size.Y * 0.7, 1) })
		end
	end
	local function covers(at: Vector3): boolean
		for _, k in keep do
			local d = (at - k.at) / k.r
			if d.X * d.X + d.Y * d.Y < 1 and at.Z < k.at.Z + 0.6 * size then
				return true
			end
		end
		return false
	end
	-- (Rays in from all round the front of it: wherever one lands on fur there's a hair, the colour of what it
	-- landed on, so markings are markings in the fur too.)
	local function round(middle: Vector3, tries: number, most: number)
		local got = 0
		for k = 0, tries - 1 do
			if rest_ and k % 12 == 0 then
				rest_()
			end
			local y = 1 - (k + 0.5) / tries * 1.86
			local a = k * 2.399963
			local r = math.sqrt(1 - y * y)
			local way = V(cos(a) * r, y, sin(a) * r)
			if way.Z < 0.34 and got < most then
				local from = middle + way * 4 * size
				local f, at, n = Fur.cast(feels, from, -way)
				if f and FURRY[f.part.Name] and f.part.Material ~= Enum.Material.Neon then
					-- (A stripe's only a line on it: its hair lies the way the rest of it does.)
					if f.part.Name == "Stripe" or f.part.Name == "Spot" or f.part.Name == "Patch" then
						n = (n + way * 2.5).Unit
					end
					-- (Away from the nose, and down.)
					local g = (at - face) * 0.55 + V(0, -0.8, 0.12) * size
					g = g - n * g:Dot(n)
					if g.Magnitude > 0.05 then
						local long = (if bird then 0.3 else 0.36) * random:NextNumber(0.85, 1.2) * size
						if covers(at) or covers(at + g.Unit * long * 0.45) or covers(at + g.Unit * long * 0.85) then
							continue
						end
						local tone = f.part.Color
						local light = random:NextNumber(-0.035, 0.06)
						local part: BasePart = Kit.egg(world, "Hair", V((if bird then 0.19 else 0.085) * size, 0.05 * size, long), CF(), Palette.shade(tone, light), SOFT)
						local rest = f.part.CFrame:ToObjectSpace(CFrame.lookAt(at, at + g.Unit, n))
						table.insert(hairs, { part = part, on = f.on or f.part, rest = rest, long = long, lift = random:NextNumber(0.03, 0.12), side = 0, up = 0, vs = 0, vu = 0, ruffle = random:NextNumber(-0.12, 0.12) })
						got += 1
					end
				end
			end
		end
	end
	local belly = root.Position + V(0, p.view.top * 0.3, 0)
	round((root * neck).Position, math.floor(many * 1.6), math.floor(many * 0.62))
	round(belly, math.floor(many * 1.5), math.floor(many * 0.42))
	return hairs
end
-- A note of where a part stands now: it can be moved while something's still growing on where it was.
function Fur.note(part: BasePart): Feel
	local as = { CFrame = part.CFrame, Size = part.Size, Name = part.Name, Color = part.Color, Material = part.Material, Transparency = part.Transparency }
	return { part = as :: any, joint = "", on = part }
end
-- All of a pet there is to grow it on (or that would be in its way), as it stands now: it can be moved while
-- it's growing.
function Fur.coat(p: Set.Puppet): { Feel }
	local feels: { Feel } = {}
	local j = p.view.rig.joints.eyes
	local eyes = if j then Set.which(p, j.weld.Part1 :: BasePart) else nil
	for _, list in { p.first, p.second } do
		for k, h in list do
			local s = h.part.Size
			if h.part.Transparency < 0.5 and math.min(s.X, s.Y, s.Z) > 0.08 * p.size and not (eyes and ((list == p.first and k == eyes) or h.on == eyes)) then
				table.insert(feels, Fur.note(h.part))
			end
		end
	end
	return feels
end

-- Put where they grow, without a wind or a hand to move them.
function Fur.lay(hairs: { Hair }, from: number?)
	for k = from or 1, #hairs do
		local h = hairs[k]
		h.part.CFrame = h.on.CFrame * h.rest * A(h.lift + h.up, h.side + h.ruffle * 0.5, 0) * CF(0, 0, -h.long * 0.42)
	end
end

return Fur
