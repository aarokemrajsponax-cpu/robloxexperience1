--!strict
-- (Build 117) The new guest's tour (shared/FirstSteps: eleven stops), kept here in the guest's own
-- record (data.firstSteps), so it carries on where they left it next visit. The walk itself, and
-- the Concierge's words, are on the guest's own screen (client World/Tour, UI/TourGuide):
--
--   * it is only for new guests: it begins by itself on a guest's very first visit (the same test
--     as the Newcomer welcome: their first visit, begun minutes ago) and never for anyone else. A
--     guest from before it existed, whose record has no tour in it, is never made new by that;
--   * it can't be skipped or replayed: a guest who leaves before the end carries on at the same
--     stop next visit; once done it never comes back;
--   * a talk stop is finished when the screen says it's been heard ("read", for the stop they're
--     on, never another); a play stop (Steal a Luxe, the Maison Basement) by its deed (a haul banked,
--     a checkpoint reached) or by coming back out ("played": the walk goes on);
--   * each stop pays a little Gilt the first time only; the end, a bow;
--   * the Boutique stop: a guest a little short for the Market's cheapest brainrot gets the
--     difference, once ever (FirstSteps.allowance, asked by the Shop at the purchase itself);
--   * a tour begun under the earlier plan (Build 115-116) starts again from the first stop of
--     this one (a finished one stays finished);
--   * nothing happens for a guest whose record didn't load (Profiles.get is nil).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fortune = require(ReplicatedStorage.Shared.Fortune)
local Plan = require(ReplicatedStorage.Shared.FirstSteps)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Gilt = require(script.Parent.Gilt)
local Profiles = require(script.Parent.Profiles)
local RemoteGuard = require(script.Parent.RemoteGuard)

local FirstSteps = {}

-- Set by Main: the attraction a guest is in; the house's places (server/Travel); the Concierge's
-- gold trail to a place.
FirstSteps.inside = function(_player: Player): string?
	return nil
end
FirstSteps.places = function(): { [string]: { name: string, at: CFrame } }
	return {}
end
FirstSteps.showWay = function(_player: Player, _place: string): boolean
	return false
end

export type Page = { v: number, step: number, done: boolean, rewarded: { [string]: boolean }, allowance: boolean?, entered: string? }

local ready: { [Player]: boolean } = {}
local remote: RemoteEvent? = nil

local function send(player: Player, message: { [string]: any })
	local r = remote
	if r and player.Parent then
		r:FireClient(player, message)
	end
end

-- The guest's tour page (made on their first load; see the top). Nil without a loaded record.
function FirstSteps.page(data: any): Page?
	if type(data) ~= "table" then
		return nil
	end
	local p = data.firstSteps
	if type(p) ~= "table" then
		return nil
	end
	p.done = p.done == true
	if type(p.rewarded) ~= "table" then
		p.rewarded = {}
	end
	-- (A tour begun under the earlier plan: from the first stop of this one.)
	if p.v ~= Plan.VERSION then
		p.v = Plan.VERSION
		if not p.done then
			p.step = 1
		end
		p.entered = nil;
		(p :: any).replay = nil
	end
	if type(p.step) ~= "number" or p.step ~= p.step then
		p.step = 1
	end
	p.step = math.clamp(math.floor(p.step), 0, #Plan.Steps + 1)
	if p.entered ~= nil and type(p.entered) ~= "string" then
		p.entered = nil
	end
	return p :: Page
end

-- Whether a guest is on the tour now (a new guest who hasn't finished it).
function FirstSteps.touring(player: Player): boolean
	local data = Profiles.get(player)
	local p = if data then FirstSteps.page(data) else nil
	return p ~= nil and not p.done and p.step >= 1 and p.step <= #Plan.Steps
end

-- Sets the page up as a guest's record loads.
function FirstSteps.arrive(player: Player, data: any)
	if type(data) ~= "table" then
		return
	end
	if type(data.firstSteps) ~= "table" then
		local visits = tonumber(data.visits) or 0
		local first = tonumber(data.firstVisit) or 0
		local fresh = visits <= 1 and (first == 0 or os.time() - first < 300)
		data.firstSteps = { v = Plan.VERSION, step = if fresh then 1 else 0, done = not fresh, rewarded = {} }
	end
	FirstSteps.push(player)
end

-- What the guest's screen is told: the stop they're on, or that the tour isn't running.
function FirstSteps.push(player: Player)
	local data = Profiles.get(player)
	local p = if data then FirstSteps.page(data) else nil
	if not p or p.done or p.step < 1 or p.step > #Plan.Steps then
		send(player, { op = "state", active = false, done = p ~= nil and p.done })
		return
	end
	local s = Plan.Steps[p.step]
	local place = FirstSteps.places()[s.place]
	send(player, {
		op = "state",
		active = true,
		step = p.step,
		of = #Plan.Steps,
		id = s.id,
		title = s.title,
		glyph = s.glyph,
		stop = s.stop,
		kind = s.kind,
		attraction = s.attraction,
		entered = p.entered == s.id,
		place = s.place,
		placeName = if place then place.name else nil,
		target = if place then place.at.Position else nil,
	})
end

local function complete(player: Player, data: any, p: Page)
	local s = Plan.Steps[p.step]
	local gilt = 0
	if not p.rewarded[s.id] then
		p.rewarded[s.id] = true
		gilt = Gilt.give(player, data, Fortune.scaled(Plan.STEP_GILT), "first_steps")
	end
	send(player, { op = "stepDone", n = p.step, of = #Plan.Steps, id = s.id, title = s.title, kind = s.kind, gilt = gilt })
	p.step += 1
	p.entered = nil
	if p.step > #Plan.Steps then
		p.done = true
		local bow = 0
		if not p.rewarded.finish then
			p.rewarded.finish = true
			bow = Gilt.give(player, data, Fortune.scaled(Plan.FINISH_GILT), "first_steps_finish")
		end
		send(player, { op = "finished", gilt = bow })
	end
	FirstSteps.push(player)
end

-- The house notes a deed (or the screen says a stop was heard, or a play stop left): the stop it
-- finishes, if it's the one they're on.
function FirstSteps.note(player: Player, event: string, arg: string?)
	local data = Profiles.get(player)
	local p = if data then FirstSteps.page(data) else nil
	if not data or not p or p.done or p.step < 1 or p.step > #Plan.Steps then
		return
	end
	local s = Plan.Steps[p.step]
	-- (Heard before Play? No: the Home Screen is the house's own welcome.)
	if event == "read" and not ready[player] then
		return
	end
	if Plan.finishes(s, event, arg) then
		complete(player, data, p)
	end
end

-- The Boutique stop: a guest a little short for the cheapest brainrot at the Market gets the
-- difference, once ever. Returns the Gilt given (0: none).
function FirstSteps.allowance(player: Player, data: any, cost: number, cheapest: number): number
	local p = FirstSteps.page(data)
	if not p or p.done or p.allowance == true or p.step < 1 or p.step > #Plan.Steps or Plan.Steps[p.step].id ~= "boutique" then
		return 0
	end
	local gilt = tonumber(data.gilt) or 0
	if cost > cheapest or gilt >= cost then
		return 0
	end
	p.allowance = true
	return Gilt.give(player, data, cost - gilt, "first_steps_allowance")
end

-- Once a second: whether a guest on a play stop is inside its attraction (they may then come back
-- out and walk on).
function FirstSteps.tick()
	for _, player in Players:GetPlayers() do
		local data = Profiles.get(player)
		local p = if data then FirstSteps.page(data) else nil
		if p and not p.done and p.step >= 1 and p.step <= #Plan.Steps then
			local s = Plan.Steps[p.step]
			if s.kind == "play" and p.entered ~= s.id and s.attraction ~= nil and FirstSteps.inside(player) == s.attraction then
				p.entered = s.id
				FirstSteps.push(player)
			end
		end
	end
end

function FirstSteps.start()
	remote = Remotes.event("FirstSteps") :: any
	RemoteGuard.event(remote :: RemoteEvent, "firstSteps", function(player: Player, message: unknown)
		if type(message) ~= "table" then
			return
		end
		local m = message :: any
		local op = m.op
		local id = if type(m.id) == "string" and #m.id <= 24 then m.id else nil
		if op == "ready" then
			ready[player] = true
			FirstSteps.push(player)
		elseif op == "read" and id then
			FirstSteps.note(player, "read", id)
		elseif op == "played" and id then
			FirstSteps.note(player, "played", id)
		elseif op == "resume" then
			-- (The House Tour key, or the Concierge: where the tour is, again. Never a replay.)
			FirstSteps.push(player)
		elseif op == "way" then
			local data = Profiles.get(player)
			local p = if data then FirstSteps.page(data) else nil
			if p and not p.done and p.step >= 1 and p.step <= #Plan.Steps then
				FirstSteps.showWay(player, Plan.Steps[p.step].place)
			end
		end
		-- ("replay" and "end" are gone: the tour is a new guest's own, and can't be skipped.)
	end)
	Profiles.Loaded:Connect(function(player: Player, data: any)
		FirstSteps.arrive(player, data)
	end)
	for _, player in Players:GetPlayers() do
		local data = Profiles.get(player)
		if data then
			FirstSteps.arrive(player, data)
		end
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		ready[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			pcall(FirstSteps.tick)
		end
	end)
end

return FirstSteps
