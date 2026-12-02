--!strict
-- (Build 115) The new guest's tour (shared/FirstSteps: the eleven steps), kept here, in the guest's
-- own record (data.firstSteps), so it carries on where they left it next visit:
--
--   * it starts by itself only for a guest on their very first visit (the same test as the
--     Newcomer welcome: their first visit, begun minutes ago). A guest from before it existed, whose
--     record simply has no tour in it, is never made new by that: their tour is marked done and
--     never appears by itself;
--   * a step is finished by doing it (the house notes the deed: FirstSteps.note), and pays a little
--     Gilt the first time only; the last pays a bow. Done, it never comes back by itself;
--   * the House Tour key replays it from the start (UI/TourGuide asks "replay"): nothing is paid
--     twice. (Build 116) A new guest's own tour can't be skipped (only folded to its pill); only a
--     replay can be ended early;
--   * the Boutique step: a guest a little short for the Market's cheapest brainrot gets the
--     difference, once ever (FirstSteps.allowance, asked by the Shop at the purchase itself);
--   * nothing happens for a guest whose record didn't load (Profiles.get is nil): no tour, nothing
--     marked done, nothing paid.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fortune = require(ReplicatedStorage.Shared.Fortune)
local Layout = require(ReplicatedStorage.Shared.Layout)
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

export type Page = { v: number, step: number, done: boolean, rewarded: { [string]: boolean }, allowance: boolean?, replay: boolean? }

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
	if type(p.step) ~= "number" or p.step ~= p.step then
		p.step = 1
	end
	p.step = math.clamp(math.floor(p.step), 0, #Plan.Steps + 1)
	p.done = p.done == true
	if type(p.rewarded) ~= "table" then
		p.rewarded = {}
	end
	return p :: Page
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

-- What the guest's screen is told: the step they're on, or that the tour isn't running.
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
		line = s.line,
		action = s.action,
		glyph = s.glyph,
		place = s.place,
		placeName = if place then place.name else nil,
		target = if place then place.at.Position else nil,
		replay = p.replay == true,
	})
end

local function complete(player: Player, data: any, p: Page)
	local s = Plan.Steps[p.step]
	local gilt = 0
	if not p.rewarded[s.id] then
		p.rewarded[s.id] = true
		gilt = Gilt.give(player, data, Fortune.scaled(Plan.STEP_GILT), "first_steps")
	end
	send(player, { op = "stepDone", n = p.step, of = #Plan.Steps, id = s.id, title = s.title, gilt = gilt })
	p.step += 1
	if p.step > #Plan.Steps then
		p.done = true
		p.replay = nil
		local bow = 0
		if not p.rewarded.finish then
			p.rewarded.finish = true
			bow = Gilt.give(player, data, Fortune.scaled(Plan.FINISH_GILT), "first_steps_finish")
		end
		send(player, { op = "finished", gilt = bow })
	end
	FirstSteps.push(player)
end

-- The house notes a deed (or where a guest stands): the step it finishes, if it's the one they're on.
function FirstSteps.note(player: Player, event: string, arg: string?)
	local data = Profiles.get(player)
	local p = if data then FirstSteps.page(data) else nil
	if not data or not p or p.done or p.step < 1 or p.step > #Plan.Steps then
		return
	end
	if not ready[player] and event == "zone" then
		return -- (not before they've pressed Play: the welcome is theirs to see)
	end
	local s = Plan.Steps[p.step]
	if Plan.finishes(s, event, arg) then
		complete(player, data, p)
	end
end

-- The Boutique step: a guest a little short for the cheapest brainrot at the Market gets the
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

-- The House Tour key: the tour again from the start (nothing pays twice).
function FirstSteps.replay(player: Player): boolean
	local data = Profiles.get(player)
	local p = if data then FirstSteps.page(data) else nil
	if not p then
		return false
	end
	p.step = 1
	p.done = false
	p.replay = true
	ready[player] = true
	FirstSteps.push(player)
	return true
end

-- (Build 116) Ending it early is only for a replay (the House Tour key): a new guest's own tour
-- can't be skipped, only folded to its pill, and it carries on where they left it next visit.
function FirstSteps.finish(player: Player): boolean
	local data = Profiles.get(player)
	local p = if data then FirstSteps.page(data) else nil
	if p and p.replay == true then
		p.done = true
		p.replay = nil
		FirstSteps.push(player)
		return true
	end
	return false
end

-- Once a second: where each guest on the tour stands (and which attraction they're in).
function FirstSteps.tick()
	for _, player in Players:GetPlayers() do
		local data = Profiles.get(player)
		local p = if data then FirstSteps.page(data) else nil
		if p and not p.done and p.step >= 1 then
			local inside = FirstSteps.inside(player)
			if inside then
				FirstSteps.note(player, "entered", inside)
			end
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				FirstSteps.note(player, "zone", Layout.zoneAt(root.CFrame.Position))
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
		local op = (message :: any).op
		if op == "ready" then
			ready[player] = true
			FirstSteps.push(player)
		elseif op == "replay" then
			FirstSteps.replay(player)
		elseif op == "end" then
			FirstSteps.finish(player)
		elseif op == "way" then
			local data = Profiles.get(player)
			local p = if data then FirstSteps.page(data) else nil
			if p and not p.done and p.step >= 1 and p.step <= #Plan.Steps then
				FirstSteps.showWay(player, Plan.Steps[p.step].place)
			end
		end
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
