--!strict
-- (Build 128) Each guest's own earning, an hour (shared/Income): their squad's rate, plus their
-- play's, measured over spells of play (Config Income.spellSeconds) from the Gilt paid for playing
-- (Gilt.pay and Gilt.payExact: the house's boosts included, the events' multiplied part and the
-- squad's jar left out). Kept in the guest's record (`income`), so it carries from visit to visit.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(ReplicatedStorage.Shared.Income)
local Gilt = require(script.Parent.Gilt)
local Profiles = require(script.Parent.Profiles)

local Income = {}

-- The squad's Gilt an hour (set by Main: server/Brainrots.rate).
Income.squad = function(_data: Profiles.Data): number
	return 0
end

type Page = { play: number }
local spell: { [Player]: { earned: number, from: number } } = {}

local function page(data: Profiles.Data): Page
	local d = data :: any
	if type(d.income) ~= "table" then
		d.income = { play = 0 }
	end
	local p = d.income
	p.play = if type(p.play) == "number" and p.play == p.play and p.play >= 0 then p.play else 0
	return p
end

-- What this guest's play earns an hour, lately.
function Income.play(data: Profiles.Data): number
	return math.floor(page(data).play)
end

-- Their whole earning an hour: squad and play.
function Income.hourly(data: Profiles.Data): number
	return math.floor(Income.squad(data) + Income.play(data))
end

-- What `hours` of it pays, never less than `floor`.
function Income.hours(data: Profiles.Data, hours: number, floor: number?): number
	return Rules.hours(Income.hourly(data), hours, floor)
end

-- Gilt paid for playing: counted toward the spell in progress.
function Income.earned(player: Player, paid: number)
	if paid <= 0 then
		return
	end
	local s = spell[player]
	if not s then
		s = { earned = 0, from = os.clock() }
		spell[player] = s
	end
	s.earned += paid
end

-- Closes a guest's spell if it has run its length (or `force`), folding it into their measure.
function Income.close(player: Player, force: boolean?)
	local s = spell[player]
	if not s then
		spell[player] = { earned = 0, from = os.clock() }
		return
	end
	local seconds = os.clock() - s.from
	if not force and seconds < Rules.spellSeconds() then
		return
	end
	local data = Profiles.get(player)
	if data and seconds >= 30 then
		local p = page(data)
		p.play = Rules.blend(p.play, s.earned, math.max(seconds, 60))
		player:SetAttribute("Income", Income.hourly(data))
	end
	spell[player] = { earned = 0, from = os.clock() }
end

function Income.start()
	table.insert(Gilt.played, Income.earned)
	Players.PlayerRemoving:Connect(function(player)
		spell[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(15)
			for _, p in Players:GetPlayers() do
				pcall(Income.close, p, false)
				local data = Profiles.get(p)
				if data then
					p:SetAttribute("Income", Income.hourly(data))
				end
			end
		end
	end)
end

return Income
