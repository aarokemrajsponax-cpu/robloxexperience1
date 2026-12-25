--!strict
-- The bricks everything is made of: a block, a ball, an egg shape, a cylinder, a ring. Walkable tops
-- and big faces carry Roblox's classic square studs; trims and small parts are smooth, so the studs
-- never shout.

local Kit = {}

-- The studs are a see-through picture laid over a part, so they take whatever colour it is. (From the
-- Creator Store, "Studs", free to use: four by four to a tile. Swap in your own upload here.)
Kit.STUDS = "rbxassetid://6927295847"
local TILE = 8 -- a tile is this wide, so each stud is two across: chunky, like a toy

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

local function dress(p: BasePart, name: string, size: Vector3, cf: CFrame, colour: Color3, look: Look?)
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

-- A ring of short bars round the Y axis of `cf`. `colours` go round it in turn.
function Kit.ring(parent: Instance, name: string, across: number, thick: number, high: number, cf: CFrame, colours: { Color3 }, bars: number, look: Look?): { Part }
	local out = {}
	local long = math.pi * across / bars * 1.12
	for k = 1, bars do
		local a = (k - 1) / bars * math.pi * 2
		table.insert(out, Kit.block(parent, name, Vector3.new(long, high, thick), cf * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, across / 2), colours[(k - 1) % #colours + 1], look))
	end
	return out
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
