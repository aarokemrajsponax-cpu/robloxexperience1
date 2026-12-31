--!strict
-- What there is to find in some of the owner's shows, and on the holidays: raccoons with bags of money, pumpkins,
-- presents, eggs. Where each one is at any moment comes only from the show's plan (Shared/Shows), so the server
-- and every screen have it in the same place without a word being sent.

local Hunts = {}

-- `at`, `to`: when it's there. `gold`: the one everybody's after.
export type Find = { at: number, to: number, spot: Vector3, gold: boolean, seed: number }

-- Everything there is to find in one part of a show, from `from` to `to`. `spot`: somewhere on the ground.
function Hunts.finds(_hunt: string, _from: number, _to: number, _random: Random, _spot: (road: boolean) -> Vector3): { Find }
	return {}
end

return Hunts
