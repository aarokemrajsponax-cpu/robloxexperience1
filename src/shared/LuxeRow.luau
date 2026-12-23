--!strict
-- (Build 150) THE LUXE ROW: Steal a Luxe as the game its name promises. Shared by the server (which
-- builds it and decides everything), every screen (which draws its HUD) and the tests.
--
-- A long marble gallery with a red-carpet RUNWAY down the middle and twelve VAULTS along it, six a
-- side, their open fronts on the runway:
--   Your vault      each guest in the server has one while they're here, their name over it. The
--                   pieces on its plinths earn Gilt every second into its till; walk onto its gold
--                   pad to collect. Saved with the guest: it's theirs again next time, wherever.
--   The runway      a Luxe piece comes down the carpet every few seconds (the odds on the board by
--                   the door, always shown); anyone can buy one as it passes, if their vault has an
--                   empty plinth. It's placed in their vault at once.
--   Stealing        walk into another guest's vault while it's open, lift a piece (hold), and carry it
--                   home to your own vault: it's yours. Carrying slows you. If its owner tags you
--                   (comes within reach) before you're home, it goes back.
--   The lock        step on your vault's lock plate: a laser curtain closes its front for a minute.
--                   Nobody comes in; the lock runs out on its own, and you step on it again.
--   Rival vaults    vaults nobody in the server holds belong to the house's rival collectors: their
--                   locks open and close on a cycle you can see, and their pieces are yours to take.
--                   It keeps the Row worth playing in a quiet server.
--   The Residence   the guarded house next door (Steal a Luxe's residence): what you bank there
--                   comes home to your vault too, while it has room.
-- What stays fair: a vault is locked for its first minute in a server, a first visit's vault can't be
-- stolen from for three minutes, a piece just placed can't be lifted for a few seconds, and nothing
-- here is sold for Robux. Positions are from the Row's origin (Config.Attractions.row.origin), y = 0
-- on the gallery's floor, +Z the north side, -Z the south.

local Fortune = require(script.Parent.Fortune)
local Plan = require(script.Parent.Luxe)

local LuxeRow = {}

---------------------------------------------------------------------------------------------------
-- The rules (numbers a test or a tuning pass reads; Config.Attractions.row can override most)
---------------------------------------------------------------------------------------------------
LuxeRow.VAULTS = 12
LuxeRow.PER_SIDE = 6
LuxeRow.SPACING = 50 -- between vaults' middles, along the runway
LuxeRow.WIDTH = 44 -- a vault's inside, across
LuxeRow.FRONT = 20 -- |z| of a vault's open front (on the runway side)
LuxeRow.BACK = 60 -- |z| of its back wall
LuxeRow.WALL_H = 16

LuxeRow.RUN_FROM = -136 -- the runway: x where a piece comes on, and where it goes off
LuxeRow.RUN_TO = 136
LuxeRow.RUN_SECONDS = 36 -- the length of the carpet
LuxeRow.RUN_HALF = 6 -- the carpet's half width
LuxeRow.SPAWN_EVERY = 5 -- a new piece on the carpet every this many seconds
LuxeRow.BUY_REACH = 14 -- studs from a passing piece to buy it

LuxeRow.PLINTHS_START = 8
LuxeRow.PLINTHS_MAX = 16
LuxeRow.PLINTHS_STEP = 2
LuxeRow.PLINTH_PRICES = { 2500, 10000, 40000, 150000 } -- raw Gilt: 8→10, 10→12, 12→14, 14→16 (raised)

LuxeRow.LOCK_SECONDS = 60
LuxeRow.JOIN_LOCK = 60 -- a vault is locked for its first minute in a server
LuxeRow.NEWCOMER_SHIELD = 180 -- a first visit's vault can't be stolen from for this long
LuxeRow.FRESH_SECONDS = 8 -- a piece just placed can't be lifted for this long
LuxeRow.STEAL_HOLD = 1.5 -- seconds to lift a piece off another vault's plinth
LuxeRow.TAG_REACH = 7 -- studs: the owner this close to the thief, and it goes back
LuxeRow.TAGGED_SECONDS = 6 -- a tagged thief can't lift again for this long
LuxeRow.CARRY_SPEED = 0.82 -- carrying a piece: this pace
LuxeRow.SELL_SHARE = 0.5 -- a piece sold back to the house: this share of its price
LuxeRow.OFFLINE_SHARE = 0.2 -- away from the game, a vault earns this share (as brainrots do)
LuxeRow.OFFLINE_HOURS = 12 -- ...for at most this long

LuxeRow.RIVAL_LOCKED = 40 -- a rival's vault: locked this long...
LuxeRow.RIVAL_OPEN = 25 -- ...then open this long, round and round (each on its own beat)
LuxeRow.RIVAL_BACK = 90 -- a piece taken from a rival is replaced after this long
LuxeRow.RIVAL_PIECES = 6

-- What a new vault starts with: two Commons, so it earns from the first second.
LuxeRow.STARTER = { "pocketWatch", "pearls" }

-- The runway's odds, by rarity (they add up to 100; shown on the board by the door). The pieces
-- are the residence's own (shared/Luxe), any of that rarity, the same chance each.
LuxeRow.Odds = {
	{ rarity = "Common", weight = 55 },
	{ rarity = "Uncommon", weight = 25 },
	{ rarity = "Rare", weight = 12 },
	{ rarity = "Epic", weight = 6 },
	{ rarity = "Legendary", weight = 1.8 },
	{ rarity = "Exclusive", weight = 0.2 },
} :: { { rarity: string, weight: number } }
LuxeRow.GOLD_CHANCE = 0.04 -- a piece comes down Gold: this chance (also shown)
LuxeRow.GOLD_MULT = 2.5 -- a Gold piece earns, and costs, this much more

-- Price for each rarity, as a share of the piece's worth (the rarer, the dearer for what it earns).
-- (A Common pays for itself in about a minute and a quarter; an Exclusive in about twenty.)
LuxeRow.PRICE_SHARE = { Common = 0.6, Uncommon = 1, Rare = 1.5, Epic = 2.5, Legendary = 5, Exclusive = 10 } :: { [string]: number }
LuxeRow.INCOME_DIVISOR = 100 -- Gilt a second = worth / this

-- The house's rival collectors (invented, nobody real), one to each vault no guest holds.
LuxeRow.Rivals = {
	"The Countess",
	"Baron Vane",
	"Madame Opal",
	"Sir Rupert Gilt",
	"Lady Marchetti",
	"The Velvet Duke",
	"Mister Kensington",
	"Contessa Lumi",
	"Old Lord Ashby",
	"The Twins Belmont",
	"Signora Vale",
	"The Collector",
}

---------------------------------------------------------------------------------------------------
-- The pieces
---------------------------------------------------------------------------------------------------
export type Item = { id: string, gold: boolean? }

-- The pieces of each rarity the runway brings.
LuxeRow.byRarity = {} :: { [string]: { Plan.Piece } }
for _, o in LuxeRow.Odds do
	LuxeRow.byRarity[o.rarity] = {}
end
for _, p in Plan.Pieces do
	local list = LuxeRow.byRarity[p.rarity]
	if list then
		table.insert(list, p)
	end
end

-- Gilt a second a piece earns in a vault (before the guest's own boosts, which Gilt.pay adds).
function LuxeRow.income(id: string, gold: boolean?): number
	local p = Plan.byId[id]
	if not p then
		return 0
	end
	-- (At the house's own scale, Config.Gilt.priceRaise: what the runway charges and what a vault
	-- earns rise together, so a piece takes as long to pay for itself whatever the scale.)
	local per = p.worth * Fortune.raised() / LuxeRow.INCOME_DIVISOR
	if gold then
		per *= LuxeRow.GOLD_MULT
	end
	return math.floor(per * 10 + 0.5) / 10
end

-- What it costs on the runway, in Gilt (the house's prices, raised like every price it shows).
function LuxeRow.price(id: string, gold: boolean?): number
	local p = Plan.byId[id]
	if not p then
		return 0
	end
	local raw = p.worth * (LuxeRow.PRICE_SHARE[p.rarity] or 1)
	if gold then
		raw *= LuxeRow.GOLD_MULT
	end
	return Fortune.raise(math.max(1, math.floor(raw + 0.5)))
end

-- What the house pays for one sold back.
function LuxeRow.sellPrice(id: string, gold: boolean?): number
	return math.floor(LuxeRow.price(id, gold) * LuxeRow.SELL_SHARE + 0.5)
end

-- A vault's Gilt a second, for what's on its plinths.
function LuxeRow.rate(items: { [number]: Item }): number
	local sum = 0
	for _, it in items do
		sum += LuxeRow.income(it.id, it.gold)
	end
	return sum
end

-- The next piece down the runway, from a roll in [0, 1) for the rarity, one for which piece of it,
-- and one for Gold. (The server rolls; this is the sum, so the board's odds are exactly what's used.)
function LuxeRow.roll(r1: number, r2: number, r3: number): Item
	local total = 0
	for _, o in LuxeRow.Odds do
		total += o.weight
	end
	local at = r1 * total
	local rarity = LuxeRow.Odds[1].rarity
	for _, o in LuxeRow.Odds do
		if at < o.weight then
			rarity = o.rarity
			break
		end
		at -= o.weight
	end
	local list = LuxeRow.byRarity[rarity]
	local piece = list[math.clamp(math.floor(r2 * #list) + 1, 1, #list)]
	return { id = piece.id, gold = r3 < LuxeRow.GOLD_CHANCE }
end

-- The price of the next plinth pair (nil: as many as there are).
function LuxeRow.plinthPrice(plinths: number): number?
	local step = math.floor((plinths - LuxeRow.PLINTHS_START) / LuxeRow.PLINTHS_STEP) + 1
	local raw = LuxeRow.PLINTH_PRICES[step]
	if not raw or plinths >= LuxeRow.PLINTHS_MAX then
		return nil
	end
	return Fortune.raise(raw)
end

---------------------------------------------------------------------------------------------------
-- The gallery
---------------------------------------------------------------------------------------------------
export type Vault = { id: number, side: number, cx: number, minX: number, maxX: number, minZ: number, maxZ: number, front: number }

-- Vault `i` (1 to 12): 1-6 along the north side, west to east; 7-12 along the south.
function LuxeRow.vault(i: number): Vault
	local north = i <= LuxeRow.PER_SIDE
	local k = if north then i - 1 else i - LuxeRow.PER_SIDE - 1
	local cx = -((LuxeRow.PER_SIDE - 1) * LuxeRow.SPACING) / 2 + k * LuxeRow.SPACING
	local side = if north then 1 else -1
	local half = LuxeRow.WIDTH / 2
	return {
		id = i,
		side = side,
		cx = cx,
		minX = cx - half,
		maxX = cx + half,
		minZ = if north then LuxeRow.FRONT else -LuxeRow.BACK,
		maxZ = if north then LuxeRow.BACK else -LuxeRow.FRONT,
		front = side * LuxeRow.FRONT,
	}
end

-- Where plinth `slot` (1 to 16) stands in vault `i`: two rows of eight, the first row nearer the front.
function LuxeRow.plinth(i: number, slot: number): Vector3
	local v = LuxeRow.vault(i)
	local row = if slot <= 8 then 0 else 1
	local k = (slot - 1) % 8
	local x = v.cx - 17.5 + k * 5
	local z = v.side * (LuxeRow.FRONT + 14 + row * 14)
	return Vector3.new(x, 0, z)
end

-- The gold collect pad and the lock plate, just inside the front, left and right.
function LuxeRow.collectPad(i: number): Vector3
	local v = LuxeRow.vault(i)
	return Vector3.new(v.cx - 15 * v.side, 0, v.side * (LuxeRow.FRONT + 5))
end
function LuxeRow.lockPlate(i: number): Vector3
	local v = LuxeRow.vault(i)
	return Vector3.new(v.cx + 15 * v.side, 0, v.side * (LuxeRow.FRONT + 5))
end
LuxeRow.PAD_HALF = 3.5 -- the pads are 7 studs square

function LuxeRow.onPad(pad: Vector3, at: Vector3): boolean
	return math.abs(at.X - pad.X) <= LuxeRow.PAD_HALF and math.abs(at.Z - pad.Z) <= LuxeRow.PAD_HALF and at.Y > -2 and at.Y < 12
end

-- Where a guest arrives: inside their own vault, facing the runway.
function LuxeRow.arrival(i: number): CFrame
	local v = LuxeRow.vault(i)
	local at = Vector3.new(v.cx, 0, v.side * (LuxeRow.FRONT + 9))
	return CFrame.lookAt(at, Vector3.new(v.cx, 0, 0))
end
-- A visitor with no vault: at the runway's west end.
LuxeRow.VISITOR = CFrame.lookAt(Vector3.new(-132, 0, 0), Vector3.new(0, 0, 0))

-- Whether a point is inside vault `i` (its floor, front to back wall).
function LuxeRow.inVault(i: number, p: Vector3): boolean
	local v = LuxeRow.vault(i)
	return p.X >= v.minX and p.X <= v.maxX and p.Z >= v.minZ and p.Z <= v.maxZ and p.Y > -4 and p.Y < LuxeRow.WALL_H + 4
end

-- The vault a point is in, if any.
function LuxeRow.vaultAt(p: Vector3): number?
	for i = 1, LuxeRow.VAULTS do
		if LuxeRow.inVault(i, p) then
			return i
		end
	end
	return nil
end

-- Where a piece is on the runway `t` seconds after it came on (nil: gone off the end).
function LuxeRow.runAt(t: number): Vector3?
	if t < 0 or t > LuxeRow.RUN_SECONDS then
		return nil
	end
	local x = LuxeRow.RUN_FROM + (LuxeRow.RUN_TO - LuxeRow.RUN_FROM) * (t / LuxeRow.RUN_SECONDS)
	return Vector3.new(x, 0, 0)
end

-- The ways out: west to the Maison, east to the Residence (Steal a Luxe's guarded house).
LuxeRow.HOME_DOOR = CFrame.lookAt(Vector3.new(-150, 0, 0), Vector3.new(0, 0, 0))
LuxeRow.RESIDENCE_DOOR = CFrame.lookAt(Vector3.new(150, 0, 0), Vector3.new(0, 0, 0))
LuxeRow.ODDS_BOARD = CFrame.lookAt(Vector3.new(-146, 9, -14), Vector3.new(0, 9, -14))

-- A rival vault's lock at time `t` (seconds): locked, and the seconds until it changes.
function LuxeRow.rivalLocked(i: number, t: number): (boolean, number)
	local cycle = LuxeRow.RIVAL_LOCKED + LuxeRow.RIVAL_OPEN
	local phase = (t + i * 7.3) % cycle
	if phase < LuxeRow.RIVAL_LOCKED then
		return true, LuxeRow.RIVAL_LOCKED - phase
	end
	return false, cycle - phase
end

return LuxeRow
