--!strict
-- (Build 117) The new guest's tour on this screen: the server keeps where it is (server/FirstSteps);
-- the Concierge walks the guest round and talks them through each part of the house
-- (World/Tour's guided walk, the same as Show me the house), letting them play Steal a Luxe and the
-- Maison Basement for a little while on the way. This only passes the server's word to the walk,
-- says each stop done and what it paid, and keeps the HOUSE TOUR key up while the tour is
-- unfinished (it shows the Concierge and where the tour is again). Only a new guest is given it;
-- it can't be skipped or replayed, and it carries on next visit where it was left.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Rules = require(ReplicatedStorage.Shared.Fortune)
local Plan = require(ReplicatedStorage.Shared.FirstSteps)
local Announce = require(script.Parent.Announce)
local Toast = require(script.Parent.Toast)
local Tour = require(script.Parent.Parent.World.Tour)

local TourGuide = {}

-- Set by Main: the screen is clear for the walk (no title, intro or welcome on it), and the guest
-- isn't seated at a table; the tour's begun or ended (the HOUSE TOUR key shows or goes).
TourGuide.isClear = function(): boolean
	return true
end
TourGuide.changed = function() end

local state: { [string]: any } = { active = false }
local ready = false

local function event(): RemoteEvent?
	local ok, r = pcall(function()
		return Remotes.event("FirstSteps")
	end)
	return if ok then r else nil
end
local function tell(message: { [string]: any })
	local r = event()
	if r then
		r:FireServer(message)
	end
end

-- Whether a new guest's tour is unfinished (the HOUSE TOUR key's for it).
function TourGuide.open(): boolean
	return state.active == true
end

-- What the server last said (for tests).
function TourGuide.state(): { [string]: any }
	return state
end

-- The walk, begun or kept in step, once the screen is clear.
local waiting = false
local function walk()
	if not state.active or not ready then
		return
	end
	if TourGuide.isClear() then
		pcall(Tour.guide, state)
		return
	end
	if waiting then
		return
	end
	waiting = true
	task.spawn(function()
		for _ = 1, 120 do
			task.wait(0.5)
			if not state.active then
				break
			end
			if TourGuide.isClear() then
				pcall(Tour.guide, state)
				break
			end
		end
		waiting = false
	end)
end

-- What the server says.
function TourGuide.on(m: { [string]: any })
	if m.op == "state" then
		local was = state.active == true
		state = m
		if m.active == true then
			-- (The walk already past the server's stop, a word lost on the way: said again.)
			local now = Tour.stepNow()
			local here = if now then (Plan.byId[now] or 0) else 0
			local there = tonumber(m.step) or 0
			if now and here > there and type(m.id) == "string" then
				tell({ op = if m.kind == "play" then "played" else "read", id = m.id })
			end
			walk()
		elseif Tour.guided() then
			Tour.stop(nil)
		end
		if was ~= (m.active == true) then
			pcall(TourGuide.changed)
		end
	elseif m.op == "resume" then
		-- (The Concierge, asked to carry on: the walk where it is, again.)
		walk()
	elseif m.op == "stepDone" then
		local gilt = tonumber(m.gilt) or 0
		if gilt > 0 then
			Toast.show(string.format("✓ %s", tostring(m.title or "")), string.format("+%s Gilt · stop %d of %d", Rules.format(gilt), tonumber(m.n) or 0, tonumber(m.of) or #Plan.Steps), 3)
		end
	elseif m.op == "finished" then
		local gilt = tonumber(m.gilt) or 0
		Toast.show("You know the Maison", if gilt > 0 then string.format("The tour's done: +%s Gilt. The Concierge is at his lectern in the Foyer whenever you need him.", Rules.format(gilt)) else "The tour's done. The Concierge is at his lectern in the Foyer whenever you need him.", 6)
	end
end

-- The HOUSE TOUR key: the Concierge, and where the tour is, again (never from the start, and only
-- while it's unfinished).
function TourGuide.replay()
	if state.active then
		tell({ op = "resume" })
		walk()
	else
		Toast.show("The Concierge", "You've seen the whole house. I'm at my lectern in the Foyer whenever you need me.", 4)
	end
end
TourGuide.resume = TourGuide.replay

-- (The Build 115 pill and card are gone: the walk is the tour.)
function TourGuide.pill(): GuiObject?
	return nil
end

function TourGuide.start()
	local r = event()
	if r then
		r.OnClientEvent:Connect(function(m: any)
			if type(m) == "table" then
				TourGuide.on(m)
			end
		end)
	end
	-- (Not before Play: the Home Screen is the house's own welcome.)
	local function ready_()
		if not Announce.ready() then
			Announce.after("firstSteps", ready_)
			return
		end
		ready = true
		tell({ op = "ready" })
		walk()
	end
	ready_()
	local _ = Players.LocalPlayer
end

return TourGuide
