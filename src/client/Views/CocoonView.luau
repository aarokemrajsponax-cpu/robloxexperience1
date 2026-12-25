--!strict
-- Draws a cocoon on every carrier the server has in the round, and brings it to life: it bobs and
-- turns while it's free, sways while it's carried, its core breathes, and what circles it circles.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Cocoon = require(ReplicatedStorage.Shared.Models.Cocoon)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Rig = require(script.Parent.Rig)

local CocoonView = {}

export type View = {
	built: Cocoon.Built,
	rig: Rig.Rig,
	orbit: { { weld: Weld, o: any } },
	halos: { { weld: Weld, base: CFrame, h: any } },
	rarity: string,
	seed: number,
}

-- One cocoon, ready to be moved by CocoonView.pose.
function CocoonView.make(rarity: string, parent: Instance): View
	local built = Cocoon.build(rarity, CFrame.new(), nil)
	local joints: { [string]: { base: CFrame, parts: { BasePart } } } = {}
	for k, h in built.halos do
		joints["halo" .. k] = { base = h.parts[1].CFrame * h.offsets[1]:Inverse(), parts = h.parts :: { any } }
	end
	for k, o in built.orbit do
		joints["orbit" .. k] = { base = CFrame.new(), parts = { o.part } }
	end
	local rig = Rig.bind(built.model, built.core, joints)
	local view: View = { built = built, rig = rig, orbit = {}, halos = {}, rarity = rarity, seed = math.random() * 10 }
	for k, h in built.halos do
		local j = rig.joints["halo" .. k]
		table.insert(view.halos, { weld = j.weld, base = j.base, h = h })
	end
	for k, o in built.orbit do
		local j = rig.joints["orbit" .. k]
		j.weld.C1 = CFrame.new()
		table.insert(view.orbit, { weld = j.weld, o = o })
	end
	built.model.Parent = parent
	return view
end

-- `lit`: how brightly it glows, 1 as normal. Used by the nests too, where it grows as it's about to open.
function CocoonView.pose(view: View, at: CFrame, now: number, lit: number?)
	view.rig.root.CFrame = at
	for _, h in view.halos do
		h.weld.C0 = h.base * CFrame.Angles(0, now * h.h.speed, 0)
	end
	for _, x in view.orbit do
		local o = x.o
		x.weld.C0 = CFrame.Angles(o.tilt, o.turn + now * o.speed, 0) * CFrame.new(0, o.high + math.sin(now * 2 + o.turn) * 0.25, -o.radius) * CFrame.Angles(now * 1.7, now * 2.1, 0)
	end
	local breath = 0.5 + 0.5 * math.sin((now + view.seed) * 2.4)
	view.built.light.Brightness = (1 + breath * 0.9) * (lit or 1)
	view.built.seam.Transparency = 0.25 * (1 - breath)
	-- (The rarest one smoulders: a slow glow runs up through its silk.)
	if view.rarity == "Mythic" then
		for k, band in view.built.bands do
			band.Color = view.built.colours[(k - 1) % #view.built.colours + 1]:Lerp(Palette.Rarity.Mythic.glow, 0.45 * math.max(0, math.sin(now * 1.8 - k * 0.7)) ^ 3)
		end
	end
end

local views: { [Instance]: View } = {}

-- The cocoon drawn on a carrier.
function CocoonView.modelOf(part: Instance): Model?
	local view = views[part]
	return if view then view.built.model else nil
end

function CocoonView.step(now: number)
	local folder = Workspace:FindFirstChild("Cocoons")
	if not folder then
		return
	end
	for part, view in views do
		if part.Parent ~= folder then
			view.built.model:Destroy()
			views[part] = nil
		end
	end
	for _, part in folder:GetChildren() do
		if part:IsA("BasePart") then
			local view = views[part]
			if not view then
				local stage = Workspace:FindFirstChild("CocoonModels")
				if not stage then
					stage = Instance.new("Folder")
					stage.Name = "CocoonModels"
					stage.Parent = Workspace
				end
				view = CocoonView.make(tostring(part:GetAttribute("Rarity")), stage :: Instance)
				views[part] = view
			end
			local t = now + view.seed
			local at = part.CFrame
			if part:GetAttribute("State") == "held" then
				at *= CFrame.Angles(math.sin(t * 5) * 0.05, 0, math.sin(t * 4) * 0.08)
			else
				at = CFrame.new(at.Position + Vector3.new(0, math.sin(t * 2) * 0.35, 0)) * CFrame.Angles(0, t * 0.8, math.sin(t * 1.3) * 0.05)
			end
			CocoonView.pose(view, at, t, nil)
		end
	end
end

return CocoonView
