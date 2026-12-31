--!strict
-- Turns loose anchored parts into one thing that moves by its root: set the root's CFrame and the
-- rest goes with it, and a joint's parts turn together by changing one weld.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)

local Rig = {}

export type Joint = { weld: Weld, base: CFrame }
export type Rig = { root: BasePart, joints: { [string]: Joint } }

local function hang(from: BasePart, p: BasePart): Weld
	local pause = Kit.rest
	if pause then
		pause()
	end
	local w = Instance.new("Weld")
	w.Part0, w.Part1 = from, p
	w.C0 = from.CFrame:Inverse() * p.CFrame
	w.Parent = p
	p.Massless = true
	p.Anchored = false
	return w
end
Rig.hang = hang

-- Everything in `model` that isn't in a joint hangs straight from the root. `joints`: by name, where
-- the joint is (from the root) and which parts turn with it.
function Rig.bind(model: Model, root: BasePart, joints: { [string]: { base: CFrame, parts: { BasePart } } }?): Rig
	local rig: Rig = { root = root, joints = {} }
	local taken: { [BasePart]: boolean } = {}
	local list: { [string]: { base: CFrame, parts: { BasePart } } } = joints or {}
	for name, j in list do
		-- (A joint's first part hangs from the root; the rest hang from that one.)
		local first = j.parts[1]
		if first then
			for k = 2, #j.parts do
				hang(first, j.parts[k])
			end
			local w = hang(root, first)
			for _, p in j.parts do
				taken[p] = true
			end
			rig.joints[name] = { weld = w, base = j.base }
			-- (Turned about the joint, not about the part's own middle.)
			w.C0 = j.base
			w.C1 = first.CFrame:Inverse() * (root.CFrame * j.base)
		end
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d ~= root and not taken[d] then
			hang(root, d)
		end
	end
	root.Anchored = true
	return rig
end

function Rig.turn(rig: Rig, name: string, by: CFrame)
	local j = rig.joints[name]
	if j then
		j.weld.C0 = j.base * by
	end
end

return Rig
