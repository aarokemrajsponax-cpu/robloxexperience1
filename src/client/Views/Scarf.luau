--!strict
-- The end of a red scarf, flying: a link behind a link. Bandit's own, and the one in the Starter Pack.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Bandit = require(ReplicatedStorage.Shared.Models.Bandit)
local Kit = require(ReplicatedStorage.Shared.Kit)

local Scarf = {}

export type Scarf = { links: { { part: BasePart, at: Vector3 } }, long: number, neck: Vector3, shown: boolean }

-- `size`: 1 for a scarf nearly five studs long.
function Scarf.make(parent: Instance, size: number, many: number): Scarf
	local s: Scarf = { links = {}, long = 0.95 * size, neck = Vector3.zero, shown = true }
	for k = 1, many do
		local part = Kit.block(parent, "ScarfEnd", Vector3.new((0.9 - k * 0.07) * size, 0.12 * math.min(1, size + 0.3), s.long * 1.12), CFrame.new(0, -440, 0), Bandit.link(k), { shadow = false })
		table.insert(s.links, { part = part :: BasePart, at = Vector3.zero })
	end
	return s
end

function Scarf.hide(s: Scarf)
	if s.shown then
		s.shown = false
		for _, link in s.links do
			link.part.Transparency = 1
		end
	end
end

-- It follows whoever's wearing it, and hangs down when they stop. `neck`: where it's tied, now.
function Scarf.step(s: Scarf, root: CFrame, neck: Vector3, now: number, dt: number)
	if not s.shown then
		s.shown = true
		s.neck = neck
		for _, link in s.links do
			link.part.Transparency = 0
			link.at = Vector3.zero
		end
	end
	local k_ = s.long / 0.95
	-- (The faster they go, the higher it streams.)
	local fast = math.min(1, (neck - s.neck).Magnitude / math.max(dt, 1e-3) / 25)
	s.neck = neck
	local before = neck
	for k, link in s.links do
		local at = if link.at == Vector3.zero or (link.at - neck).Magnitude > 20 then before + root.LookVector * -s.long * k else link.at
		at += (Vector3.new(0, fast * 16 - 9, 0) + root.LookVector * -5) * dt * k_ + root.RightVector * (math.sin(now * 13 - k * 1.1) * 2.2 * dt * k * k_)
		local gap = at - before
		at = before + (if gap.Magnitude > 0.05 then gap.Unit else -root.LookVector) * s.long
		link.at = at
		link.part.CFrame = CFrame.lookAt(before:Lerp(at, 0.5), at)
		before = at
	end
end

return Scarf
