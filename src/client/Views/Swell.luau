--!strict
-- Makes a whole pet or a whole cocoon bigger or smaller while it's moving: every part of it, where each hangs,
-- and what its view knows of its size. (Made once, at the size it was built; asked for a size as often as
-- anybody likes. It does nothing when it's that size already.)

local CocoonView = require(script.Parent.CocoonView)
local PetView = require(script.Parent.PetView)
local Rig = require(script.Parent.Rig)

local Swell = {}

export type Swell = {
	by: number, -- how many times the size it was built
	parts: { { p: BasePart, size: Vector3 } },
	welds: { Weld },
	joints: { Rig.Joint },
	lights: { { l: PointLight, range: number } },
	also: (ratio: number) -> (), -- what its own view has to be told
}

local function grown(cf: CFrame, ratio: number): CFrame
	return cf + cf.Position * (ratio - 1)
end

local function of(model: Model, rig: Rig.Rig, also: (ratio: number) -> ()): Swell
	local s: Swell = { by = 1, parts = {}, welds = {}, joints = {}, lights = {}, also = also }
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(s.parts, { p = d, size = d.Size })
		elseif d:IsA("Weld") then
			table.insert(s.welds, d)
		elseif d:IsA("PointLight") then
			table.insert(s.lights, { l = d, range = d.Range })
		end
	end
	for _, j in rig.joints do
		table.insert(s.joints, j)
	end
	return s
end

function Swell.pet(view: PetView.View): Swell
	return of(view.model, view.rig, function(ratio)
		view.size *= ratio
		view.top *= ratio
		view.float *= ratio
		view.blink *= ratio
		view.neck = if view.neck then grown(view.neck, ratio) else nil
		for _, a in view.sways do
			a.base = grown(a.base, ratio)
		end
	end)
end

function Swell.cocoon(view: CocoonView.View): Swell
	return of(view.built.model, view.rig, function(ratio)
		for _, h in view.halos do
			h.base = grown(h.base, ratio)
		end
		for _, x in view.orbit do
			x.o.radius *= ratio
			x.o.high *= ratio
		end
	end)
end

-- (Before it's posed for this frame, not after: posing it puts everything that turns where it goes.)
function Swell.to(s: Swell, by: number)
	local to = math.max(0.05, by)
	local ratio = to / s.by
	if math.abs(ratio - 1) < 0.004 then
		return
	end
	s.by = to
	for _, x in s.parts do
		-- (Never thinner than Roblox makes anything.)
		x.p.Size = (x.size * to):Max(Vector3.one * 0.05)
	end
	for _, w in s.welds do
		w.C0, w.C1 = grown(w.C0, ratio), grown(w.C1, ratio)
	end
	for _, j in s.joints do
		j.base = grown(j.base, ratio)
	end
	for _, x in s.lights do
		x.l.Range = math.min(60, x.range * to)
	end
	s.also(ratio)
end

return Swell
