--!strict
-- The Empire: everything the house does toward its one aim (build your fortune, master the Maison,
-- become the wealthiest), started together and wired to the rest of the house in one place.
--   Fortune      what every guest owns, the wealth ranks and the Wealthiest boards
--   Herald       feats told to the whole house
--   Prestige     the ten laurels, earned for good from what a guest has done
--   Attractions  Steal a Luxe, the Maison Basement and the Executive Suite (server/Attractions)
-- Each part starts on its own: one that fails is reported in Output and the rest carry on.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Names = require(ReplicatedStorage.Shared.Names)
local Rules = require(ReplicatedStorage.Shared.Fortune)
local Wardrobe = require(ReplicatedStorage.Shared.Wardrobe)
local Attractions = require(script.Parent.Attractions)
local Fortune = require(script.Parent.Fortune)
local Herald = require(script.Parent.Herald)
local Prestige = require(script.Parent.Prestige)
local RemoteGuard = require(script.Parent.RemoteGuard)

local Empire = {}

---------------------------------------------------------------------------------------------------
-- Hooks (set by Main)
---------------------------------------------------------------------------------------------------
-- Whether a guest is busy at a table (the Salon, a duel, the Ballroom).
Empire.isSeated = function(_player: Player): boolean
	return false
end
-- A badge (Achievements.award), and a count for the Badge Book and XP (AdminService.tally).
Empire.award = function(_player: Player, _key: string) end
Empire.tally = function(_player: Player, _stat: string, _n: number, _once: string?) end
-- Whether a guest is the owner.
Empire.isOwner = function(_player: Player): boolean
	return false
end

Empire.Fortune = Fortune
Empire.Herald = Herald
Empire.Attractions = Attractions
Empire.Prestige = Prestige

local started: { string } = {}
local function part(name: string, fn: () -> ())
	local ok, err = xpcall(fn :: any, function(e: any)
		return debug.traceback(tostring(e))
	end)
	if ok then
		table.insert(started, name)
	else
		warn(string.format("[Maison] The Empire: %s didn't start: %s", name, tostring(err)))
	end
end

local ASK_KEYS = { op = true, id = true, n = true, on = true }

-- (Build 129) More of the house's answers on this remote, set at boot (the streak's keeping...).
Empire.ops = {} :: { [string]: (Player, { [string]: any }) -> any }

local function onAsk(player: Player, request: unknown): any
	local r = RemoteGuard.message(request, 4, 0)
	if not r then
		RemoteGuard.reject(player, "empireAsk", "malformed")
		return { ok = false, why = "That isn't something the house does." }
	end
	for k in r do
		if not ASK_KEYS[k] then
			RemoteGuard.reject(player, "empireAsk", "malformed")
			return { ok = false, why = "That isn't something the house does." }
		end
	end
	local hook = if type(r.op) == "string" then Empire.ops[r.op :: string] else nil
	if hook then
		return hook(player, r)
	end
	if r.op == "fortune" then
		return Fortune.view(player)
	elseif r.op == "prestige" then
		return Prestige.view(player)
	elseif r.op == "flourish" then
		return Prestige.flourish(player)
	end
	return { ok = false, why = "That isn't something the house does." }
end

function Empire.start()
	part("Fortunes", function()
		-- A new wealth rank: the guest is told, and from a certain rank the whole house.
		Fortune.ranked = function(player: Player, rank: Rules.Rank, number: number, public: boolean)
			-- (Build 119) With the piece the rank unlocks, for good.
			local gift = Wardrobe.forRank(number)
			Remotes.event("Empire"):FireClient(player, { op = "rank", rank = number, name = rank.name, line = rank.line, gift = gift and gift.name or nil })
			Empire.tally(player, "wealthRanks", 1, "rank" .. number)
			Prestige.sync(player)
			if public then
				Herald.feat(player, { kind = "rank", title = "A NEW " .. string.upper(rank.name), line = "has built a fortune worthy of the name " .. rank.name, glyph = "👑", worth = rank.at })
			end
		end
		-- (Build 119) The Richest Guest here: the house is told who wears the crown now (not more
		-- than once a minute and a half), and the guest it passed from hears who took it.
		local lastCrowned = -math.huge
		Fortune.crowned = function(player: Player, before: Player?)
			if before then
				Remotes.event("Empire"):FireClient(before, { op = "dethroned", name = Names.of(player) })
			end
			if os.clock() - lastCrowned < 90 then
				return
			end
			lastCrowned = os.clock()
			local worth = player:GetAttribute("FortuneEarned")
			Herald.feat(player, { kind = "richest", title = "THE RICHEST GUEST HERE", line = "is now the richest guest in this server", glyph = "👑", worth = if type(worth) == "number" then worth else nil })
		end
		Fortune.start()
	end)
	-- (Build 93) The Wealthiest boards on the Foyer's back wall, in sight of the front door.
	part("The Wealthiest boards", function()
		require(script.Parent.WealthBoards).start()
	end)
	part("The herald", Herald.start)
	part("Prestige", Prestige.start)
	-- The Grand Ballroom's Hall of Fame: the house's best on six boards, from every server.
	part("The Hall of Fame", function()
		require(script.Parent.HallOfFame).start()
	end)
	part("The attractions", function()
		Attractions.isSeated = function(player: Player): boolean
			return Empire.isSeated(player)
		end
		Attractions.award = function(player: Player, key: string)
			Empire.award(player, key)
		end
		Attractions.tally = function(player: Player, stat: string, n: number, once: string?)
			Empire.tally(player, stat, n, once)
		end
		Attractions.isOwner = function(player: Player): boolean
			return Empire.isOwner(player)
		end
		Attractions.start()
	end)
	part("The Empire's questions", function()
		RemoteGuard.invoke(Remotes.func("EmpireAsk"), "empireAsk", onAsk)
	end)
end

-- For tests.
function Empire.started(): { string }
	return started
end

return Empire
