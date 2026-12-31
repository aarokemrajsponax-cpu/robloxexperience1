--!strict
-- Now and then, in a quiet moment: what'll be waiting for them if they stop now and come back. Their pets go on
-- earning, a cocoon goes on hatching, and there's a present for tomorrow. Small, gone in a few seconds, and only
-- ever what's true of theirs. (Never in a fight, nor over anything they're doing.)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Presents = require(ReplicatedStorage.Shared.Presents)
local Short = require(ReplicatedStorage.Shared.Short)
local UI = script.Parent.Parent.UI
local Goodbye = require(UI.Goodbye)
local Hud = require(UI.Hud)
local Look = require(UI.Look)
local Herald = require(UI.Herald)
local Toasts = require(UI.Toasts)

local SeeYou = {}
local C = Config.SeeYou

type Say = { title: string, line: string, short: string, colour: Color3, pet: string?, finish: string?, cocoon: string?, icon: string? }
local due: number? = nil -- when the next one is
local turn = 0
local quiet = 0

-- What there is to say, each in its turn. nil: it isn't so for them, just now.
local SAYS: { (save: any, now: number, income: number) -> Say? } = {
	function(save, now)
		local d = Goodbye.due(save, now)
		if d.money < 1 then
			return nil
		end
		local sum = "+" .. Short.money(d.money)
		return { title = sum .. " by tomorrow!", line = "Your pets earn while you're away.", short = "Your pets earn while you're away: " .. sum .. " by tomorrow!", colour = Palette.Gold, pet = d.id, finish = d.finish, icon = "Coin" }
	end,
	function(save, now, income)
		-- (The next one's told once today's is theirs.)
		if save.presents.got == 0 or Presents.due(save.presents, now) then
			return nil
		end
		local present = Presents.at(save.presents.got + 1)
		local what = if present.cocoon then Short.one(present.cocoon) .. " cocoon" else Short.money(Presents.pay(present, income))
		return { title = "A present tomorrow!", line = "Come back for " .. what .. ".", short = "Tomorrow's present: " .. what .. "!", colour = if present.cocoon then Look.rarity(present.cocoon) else Palette.Purple, cocoon = present.cocoon, icon = "Gift" }
	end,
	function(save, now)
		local best: { rarity: string, opens: number }? = nil
		for _, h in save.hatching do
			if h.opens - now >= C.hatching and Config.Rarities[h.rarity] and (not best or h.opens > best.opens) then
				best = h
			end
		end
		if not best then
			return nil
		end
		return { title = "It hatches while you're away!", line = best.rarity .. ": ready in " .. Short.time(best.opens - now) .. ".", short = "Your " .. best.rarity .. " cocoon goes on hatching while you're away!", colour = Look.rarity(best.rarity), cocoon = best.rarity }
	end,
}

-- The next that's so.
function SeeYou.next(save: any, now: number, income: number): Say?
	for _ = 1, #SAYS do
		turn = turn % #SAYS + 1
		local say = SAYS[turn](save, now, income)
		if say then
			return say
		end
	end
	return nil
end

-- `free`: nothing's going on; `home`: they're on the island (elsewhere it's one line).
function SeeYou.step(now: number, dt: number, serverNow: number, save: any, income: number, free: boolean, home: boolean)
	local at = due or now + C.first
	due = at
	quiet = if free then quiet + dt else 0
	if now < at or quiet < C.quiet then
		return
	end
	due, quiet = now + C.every, 0
	local say = SeeYou.next(save, serverNow, income)
	if not say then
		return
	end
	if home then
		Herald.show({ title = say.title, line = say.line, colour = say.colour, pet = say.pet, finish = say.finish, cocoon = say.cocoon, icon = say.icon, life = C.life })
	else
		Toasts.show(say.short, Palette.shade(say.colour, 0.3), function(box)
			if say.cocoon then
				Hud.eggIcon(box, say.cocoon)
			else
				Hud.icon(box, say.icon or "Coin")
			end
		end, C.life)
	end
end

return SeeYou
