--!strict
-- What moves in a sky in ways of its own: a shoal of fish, ghosts, petals on the wind, a mirror ball. The sky says
-- once what there is, and it's built a bit at a time, so nobody's screen stops for it. Then, so many times a second,
-- it says where each of them is; and they're all moved in one go, and come and go as the sky does.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Kit = require(ReplicatedStorage.Shared.Kit)
local SkyKit = require(script.Parent.SkyKit)
local Spare = require(script.Parent.Parent.Spare)

local Crew = {}

local RATE = 1 / 24 -- (it's all a long way off)
local STEPS = 40 -- from clear to solid

-- One of them, of as many parts as it needs: where it is in the lists, and each part from its middle.
export type One = { first: number, offs: { CFrame } }
export type Crew = {
	-- `make` builds it in `f`, round the middle of the world and looking along -Z.
	add: (make: (f: Instance) -> ()) -> One,
	put: (one: One, at: CFrame) -> (),
	hide: (one: One, much: number) -> (), -- 0: as it was built, 1: gone
	-- A light, with no hard edge to it (SkyKit.ray), from its own middle to `way`. `glow` says how bright.
	ray: (way: Vector3, from: number, to: number, colour: Color3, see: { number }) -> (One, Beam),
	glow: (beam: Beam, much: number) -> (),
}

-- For a sky's `live`: `build` makes everything, and gives back what's to be done with it each time.
function Crew.start(folder: Folder, build: (c: Crew) -> (n: SkyKit.Now) -> ()): (n: SkyKit.Now) -> ()
	local parts: { BasePart }, to: { CFrame } = {}, {}
	local plain: { number }, gone: { number }, seen: { number } = {}, {}, {}
	local beams: { [Beam]: number } = {}
	local hold = Instance.new("Folder")
	local function add(make: (f: Instance) -> ()): One
		local f = Instance.new("Folder")
		make(f)
		local one: One = { first = #parts + 1, offs = {} }
		for _, p in f:GetChildren() do
			if p:IsA("BasePart") then
				table.insert(parts, p)
				table.insert(to, p.CFrame)
				table.insert(one.offs, p.CFrame)
				table.insert(plain, p.Transparency)
				table.insert(gone, 0)
				table.insert(seen, -1)
				p.Transparency = 1
				p.Parent = hold
			end
		end
		return one
	end
	local crew: Crew = {
		add = add,
		put = function(one, at)
			for k, off in one.offs do
				to[one.first + k - 1] = at * off
			end
		end,
		hide = function(one, much)
			for k = one.first, one.first + #one.offs - 1 do
				gone[k] = much
			end
		end,
		ray = function(way, from, wide, colour, see)
			local beam: Beam? = nil
			local one = add(function(f)
				local p, b = SkyKit.ray("Ray", CFrame.new(), way, from, wide, colour, see)
				p.Parent, beam = f, b
			end)
			return one, beam :: Beam
		end,
		glow = function(beam, much)
			beams[beam] = much
		end,
	}
	local step: ((n: SkyKit.Now) -> ())? = nil
	local tock = RATE
	return function(n)
		local go = step
		if not go then
			local made = Spare.make("sky " .. folder.Name, function(): (n: SkyKit.Now) -> ()
				return build(crew)
			end)
			if not made then
				return
			end
			step, go = made, made
			for _, p in hold:GetChildren() do
				p.Parent = folder
			end
		end
		tock += n.dt
		if not go or tock < RATE then
			return
		end
		tock = 0
		go(n)
		Workspace:BulkMoveTo(parts, to, Enum.BulkMoveMode.FireCFrameChanged)
		for k, p in parts do
			local see = math.round((1 - plain[k]) * (1 - gone[k]) * n.here * STEPS) / STEPS
			if see ~= seen[k] then
				seen[k] = see
				p.Transparency = 1 - see
			end
		end
		for beam, much in beams do
			beam.Brightness = much * n.here
		end
	end
end

-- (What most of them are made of: nothing up there throws a shadow.)
Crew.LIT = { material = Enum.Material.Neon, shadow = false } :: Kit.Look
Crew.PLAIN = { shadow = false } :: Kit.Look
function Crew.lit(fade: number): Kit.Look
	return { material = Enum.Material.Neon, fade = fade, shadow = false }
end
function Crew.clear(fade: number): Kit.Look
	return { fade = fade, shadow = false }
end

return Crew
