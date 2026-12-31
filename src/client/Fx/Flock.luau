--!strict
-- A great many parts of one sky that all move in ways of their own: rings of a twister, sparks out of a volcano,
-- saucers. Each is moved by where it should be and they all go in one call, twenty-four times a second; and they
-- come and go together, faded.

local Workspace = game:GetService("Workspace")

local Flock = {}

local EVERY = 1 / 24

type Bird = { part: BasePart, fade: number }
-- A few parts that keep their places round one spot: a saucer, a palm tree.
export type Group = { parts: { BasePart }, offs: { CFrame } }
export type Flock = {
	-- One more part, as see-through as it was made. (`off`: where it is in `group`, if it's in one.)
	add: <T>(p: T & BasePart, group: Group?, off: CFrame?) -> T,
	move: (p: BasePart, to: CFrame) -> (),
	put: (group: Group, to: CFrame) -> (),
	-- Is it time to move them again? And how long since they were.
	due: (dt: number) -> number?,
	-- How much of them there is, 0 to 1.
	fade: (x: number) -> (),
	-- One of them more or less see-through than it was made, for good.
	dim: (p: BasePart, fade: number) -> (),
	done: () -> (),
}

function Flock.group(): Group
	return { parts = {}, offs = {} }
end

function Flock.new(): Flock
	local birds: { Bird } = {}
	local of: { [BasePart]: Bird } = {}
	local moving: { BasePart }, to: { CFrame } = {}, {}
	local since, shown = EVERY, -1
	local flock = {}
	function flock.add(p: any, group: Group?, off: CFrame?): any
		local bird = { part = p, fade = p.Transparency }
		table.insert(birds, bird)
		of[p] = bird
		if group then
			table.insert(group.parts, p)
			table.insert(group.offs, off or CFrame.new())
		end
		return p
	end
	function flock.move(p: BasePart, at: CFrame)
		table.insert(moving, p)
		table.insert(to, at)
	end
	function flock.put(group: Group, at: CFrame)
		for k, p in group.parts do
			table.insert(moving, p)
			table.insert(to, at * group.offs[k])
		end
	end
	function flock.due(dt: number): number?
		since += dt
		if since < EVERY then
			return nil
		end
		local gone = since
		since = 0
		return gone
	end
	function flock.fade(x: number)
		if x ~= shown then
			shown = x
			for _, b in birds do
				b.part.Transparency = 1 - (1 - b.fade) * x
			end
		end
	end
	function flock.dim(p: BasePart, fade: number)
		local b = of[p]
		if b.fade ~= fade then
			b.fade = fade
			p.Transparency = 1 - (1 - fade) * math.max(0, shown)
		end
	end
	function flock.done()
		if #moving > 0 then
			Workspace:BulkMoveTo(moving, to, Enum.BulkMoveMode.FireCFrameChanged)
			table.clear(moving)
			table.clear(to)
		end
	end
	return flock :: any
end

return Flock
