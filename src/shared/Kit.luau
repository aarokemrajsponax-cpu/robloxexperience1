--!strict
-- The bricks everything is made of: a block, a ball, an egg shape, a cylinder, a ring. Walkable tops
-- and big faces carry Roblox's classic square studs; trims and small parts are smooth, so the studs
-- never shout.

local Kit = {}

-- The studs are a see-through picture laid over a part, so they take whatever colour it is. (From the
-- Creator Store, "Studs", free to use: four by four to a tile. Swap in your own upload here.)
Kit.STUDS = "rbxassetid://6927295847"
local TILE = 4 -- a tile is this wide, so each stud is one across: the classic size

export type Look = {
	studs: string?, -- which faces have studs: any of T B F K L R (top, bottom, front, back, left, right)
	tile: number?,
	material: Enum.Material?,
	fade: number?, -- transparency
	shine: number?, -- reflectance
	solid: boolean?, -- can be bumped into (off unless said)
	shadow: boolean?,
}

local FACES: { [string]: Enum.NormalId } = {
	T = Enum.NormalId.Top,
	B = Enum.NormalId.Bottom,
	F = Enum.NormalId.Front,
	K = Enum.NormalId.Back,
	L = Enum.NormalId.Left,
	R = Enum.NormalId.Right,
}

-- Something to keep a whole place in. (Persistent: if Roblox is only sending each player the part of the
-- world they're near, they still have all of this from the start. Otherwise the arena's floor might not
-- be there yet when the elevator lands.)
function Kit.place(name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	return m
end

-- (Called before each part is made, by whoever would rather not have them all made at once: client/Spare.)
Kit.rest = nil :: (() -> ())?

local function dress(p: BasePart, name: string, size: Vector3, cf: CFrame, colour: Color3, look: Look?)
	local pause = Kit.rest
	if pause then
		pause()
	end
	local l: Look = look or {}
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = colour
	p.Material = l.material or Enum.Material.SmoothPlastic
	p.Transparency = l.fade or 0
	p.Reflectance = l.shine or 0
	p.CanCollide = l.solid == true
	p.CanTouch = false
	p.CanQuery = l.solid == true
	p.CastShadow = l.shadow ~= false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if l.studs then
		for code, face in FACES do
			if string.find(l.studs, code, 1, true) then
				Kit.stud(p, face, l.tile)
			end
		end
	end
end

function Kit.stud(p: BasePart, face: Enum.NormalId, tile: number?)
	local t = Instance.new("Texture")
	t.Name = "Studs"
	t.Texture = Kit.STUDS
	t.Face = face
	t.StudsPerTileU = tile or TILE
	t.StudsPerTileV = tile or TILE
	t.Parent = p
end

function Kit.block(parent: Instance, name: string, size: Vector3, cf: CFrame, colour: Color3, look: Look?): Part
	local p = Instance.new("Part")
	dress(p, name, size, cf, colour, look)
	p.Parent = parent
	return p
end

function Kit.ball(parent: Instance, name: string, across: number, at: CFrame, colour: Color3, look: Look?): Part
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	dress(p, name, Vector3.new(across, across, across), at, colour, look)
	p.Parent = parent
	return p
end

-- Standing up along its own Y axis.
function Kit.cylinder(parent: Instance, name: string, across: number, high: number, cf: CFrame, colour: Color3, look: Look?): Part
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder
	dress(p, name, Vector3.new(high, across, across), cf * CFrame.Angles(0, 0, math.rad(90)), colour, look)
	p.Parent = parent
	return p
end

-- A stretched ball: eggs, petals, wings, paws.
function Kit.egg(parent: Instance, name: string, size: Vector3, cf: CFrame, colour: Color3, look: Look?): Part
	local p = Instance.new("Part")
	dress(p, name, size, cf, colour, look)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	p.Parent = parent
	return p
end

function Kit.wedge(parent: Instance, name: string, size: Vector3, cf: CFrame, colour: Color3, look: Look?): WedgePart
	local p = Instance.new("WedgePart")
	dress(p, name, size, cf, colour, look)
	p.Parent = parent
	return p
end

-- A flat triangle between three points, made of two wedges.
function Kit.triangle(parent: Instance, name: string, a: Vector3, b: Vector3, c: Vector3, thick: number, colour: Color3, look: Look?): { WedgePart }
	local ab, ac, bc = b - a, c - a, c - b
	local x, y, z = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if x > y and x > z then
		c, a = a, c
	elseif y > z and y > x then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab).Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local high = math.abs(ab:Dot(up))
	return {
		Kit.wedge(parent, name, Vector3.new(thick, high, math.abs(ab:Dot(back))), CFrame.fromMatrix((a + b) / 2, right, up, back), colour, look),
		Kit.wedge(parent, name, Vector3.new(thick, high, math.abs(ac:Dot(back))), CFrame.fromMatrix((a + c) / 2, -right, up, -back), colour, look),
	}
end

-- An eight-sided block, `wide` from flat side to flat side: four blocks crossed.
function Kit.octagon(parent: Instance, name: string, wide: number, high: number, cf: CFrame, colour: Color3, look: Look?)
	local side = wide * math.tan(math.rad(22.5))
	for k = 0, 3 do
		-- (Each a hair lower than the last, so their tops never fight.)
		Kit.block(parent, name, Vector3.new(wide, high - k * 0.02, side), cf * CFrame.Angles(0, k * math.rad(45), 0), colour, look)
	end
end

-- A ring of short bars round the Y axis of `cf`. `colours` go round it in turn.
function Kit.ring(parent: Instance, name: string, across: number, thick: number, high: number, cf: CFrame, colours: { Color3 }, bars: number, look: Look?): { Part }
	local out = {}
	local long = math.pi * across / bars * 1.12
	-- (Bars overlap at their ends: in more than one colour, every other one stands a hair proud, or
	-- the two would flicker through each other there.)
	local proud = if #colours > 1 then math.min(0.04, high * 0.1) else 0
	for k = 1, bars do
		local a = (k - 1) / bars * math.pi * 2
		table.insert(out, Kit.block(parent, name, Vector3.new(long, high, thick), cf * CFrame.Angles(0, a, 0) * CFrame.new(0, (k % 2) * proud, across / 2), colours[(k - 1) % #colours + 1], look))
	end
	return out
end

-- Half a ring, standing up: an arch over the X axis of `cf`, `across` between the middles of its feet.
function Kit.arch(parent: Instance, name: string, across: number, thick: number, deep: number, cf: CFrame, colour: Color3, bars: number, look: Look?)
	local r = across / 2
	local long = 2 * (r + thick / 2) * math.tan(math.pi / bars / 2)
	for k = 1, bars do
		Kit.block(parent, name, Vector3.new(thick, long, deep), cf * CFrame.Angles(0, 0, (k - 0.5) / bars * math.pi) * CFrame.new(r, 0, 0), colour, look)
	end
end

-- Turns a figure's loose parts into one model that moves by its first part.
function Kit.model(parent: Instance?, name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	if parent then
		m.Parent = parent
	end
	return m
end

-- A group of small things only worth drawing from close by: each screen puts it away while its player is
-- further than `near` from `at` (client/Views/Near). Nothing a script looks for belongs in one.
function Kit.group(parent: Instance, name: string, at: Vector3, near: number): Model
	local m = Kit.model(parent, name)
	m:SetAttribute("At", at)
	m:SetAttribute("Near", near)
	return m
end

-- Puts every small loose part straight inside `place` into one such group. The island and the arena are so
-- far apart that from one, anything this small in the other is a dot. (Floors, walls and big shapes stay
-- where they are, and so does anything with a marker, a light or a sign on it.)
Kit.SMALL = 14
function Kit.tidy(place: Instance, at: Vector3, near: number): Model
	local far = Kit.group(place, "Far", at, near)
	for _, p in place:GetChildren() do
		if p:IsA("BasePart") and not p.CanCollide and p.Anchored and math.max(p.Size.X, p.Size.Y, p.Size.Z) < Kit.SMALL then
			local plain = true
			for name in p:GetAttributes() do
				plain = plain and name == "Tree"
			end
			for _, d in p:GetChildren() do
				plain = plain and (d:IsA("DataModelMesh") or d:IsA("Texture"))
			end
			if plain then
				p.Parent = far
			end
		end
	end
	return far
end

function Kit.light(parent: Instance, colour: Color3, bright: number, range: number): PointLight
	local l = Instance.new("PointLight")
	l.Color = colour
	l.Brightness = bright
	l.Range = range
	l.Shadows = false
	l.Parent = parent
	return l
end

return Kit
