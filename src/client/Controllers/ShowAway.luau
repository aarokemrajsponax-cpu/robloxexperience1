--!strict
-- One of the owner's shows for somebody who isn't on the island: up in an arena, or in Vespera's Domain. Nobody's
-- camera is taken and there's no scene before it (that's ShowScene's, at home). Its name goes up quickly as the sky
-- turns, and each part's as it begins, small, high up, and only at a moment when nothing that matters is on the
-- screen; and one quiet line, where the round's own are, says what to do. The sky itself is Views/ShowView's.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Seasons = require(ReplicatedStorage.Shared.Seasons)
local Shows = require(ReplicatedStorage.Shared.Shows)
local Effects = require(script.Parent.Parent.Fx.Effects)
local Sounds = require(script.Parent.Parent.Fx.Sounds)
local Billing = require(script.Parent.Parent.UI.Billing)
local Doors = require(script.Parent.Parent.UI.Doors)
local Herald = require(script.Parent.Parent.UI.Herald)
local Hud = require(script.Parent.Parent.UI.Hud)
local ShowView = require(script.Parent.Parent.Views.ShowView)
local Weather = require(script.Parent.Parent.Views.Weather)
local Court = require(script.Parent.Court)
local ShowScene = require(script.Parent.ShowScene)

local S = Config.Shows
local ShowAway = {}

local player = Players.LocalPlayer
local V = Vector3.new
local LATE = 6 -- seconds a name waits for its moment, and then it isn't said at all

-- Where this player is, by its name in Shared/Shows.PLACES.
function ShowAway.place(): string
	local at = player:GetAttribute("Place")
	if at == "domain" then
		return "domain"
	elseif at == "arena" then
		local arena = Workspace:FindFirstChild("Arena")
		local map = arena and arena:GetAttribute("Map")
		return if type(map) == "string" and Shows.arena(map) then map else "Garden"
	end
	return "home"
end

-- How much of the round's left; nil when they aren't fighting one.
local function left(): number?
	local round = ReplicatedStorage:FindFirstChild("Round")
	local ends = round and round:GetAttribute("EndsAt")
	if not round or round:GetAttribute("Phase") ~= "Fight" or type(ends) ~= "number" then
		return nil
	end
	return ends - Workspace:GetServerTimeNow()
end
-- Is there room for a name? Never over the count in, the last seconds, who won, a cocoon that's been called out, or
-- anything of Vespera's.
local function free(place: string): boolean
	if Herald.busy() or Billing.busy() or Doors.covered() or Doors.shutting() then
		return false
	elseif place == "domain" then
		return Court.clear()
	end
	local round = ReplicatedStorage:FindFirstChild("Round")
	local phase = round and round:GetAttribute("Phase")
	local time = left()
	return phase ~= "Look" and phase ~= "Results" and Hud.calling() <= 0 and (time == nil or (time > S.Away.quiet and time < Config.Round.fightTime - 2))
end

type Name = { at: number, name: string, line: string, colour: Color3, sound: string }
local next_: Name? = nil -- waiting for its moment
local told: { [string]: boolean } = {} -- what's been said, of this show
local which: unknown = nil
local counted = 0
local named = -math.huge -- till when there's one up

local function say(what: string, name: string, line: string, colour: Color3, sound: string)
	if not told[what] then
		told[what] = true
		next_ = { at = os.clock(), name = name, line = line, colour = colour, sound = sound }
	end
end

local function names(plan: Shows.Plan, t: number, place: string)
	local about = S.List[plan.id]
	local colour = about.colour or S.Acts[plan.acts[1].kind].colour
	if t < 0 then
		-- (Said beforehand: the last few seconds, out loud.)
		local n = math.ceil(-t)
		if n <= 5 and n ~= counted then
			counted = n
			-- (Each takes the place of the last.)
			if next(told) ~= nil or free(place) then
				told.count = true
				named = os.clock() + 1.2
				Billing.title(tostring(n), plan.name, colour, true, 1.2)
				Sounds.play("tick", { pitch = 0.8 + (5 - n) * 0.12 })
			end
		end
		return
	end
	counted = 0
	local alone = #plan.acts == 1
	if t >= S.beat and t < S.beat + 3 then
		say("name", plan.name, if alone then S.Acts[plan.acts[1].kind].line elseif about.money then about.money .. "x money and " .. (about.luck or 1) .. "x luck!" else "Look up!", colour, "reveal")
	end
	local act = Shows.act(plan, t)
	if act and not alone and t - act.from < 3 then
		local a = S.Acts[act.kind]
		say("part" .. act.from, string.upper(a.name), a.line, a.colour, "reveal")
	elseif t >= plan.ends and t < plan.ends + 2 and about.money then
		local minutes = math.max(1, math.floor(((about.boost or 0) * 60 - t) / 60 + 0.5))
		say("over", "WHAT A SHOW!", about.money .. "x money and " .. (about.luck or 1) .. "x luck for " .. minutes .. " more minutes", about.colour or colour, "fanfare")
	end
end

-- What there is to do in it just now, for the quiet line. (`at`: where they are.)
local quiet: { text: string, hot: boolean }? = nil
local function doing(plan: Shows.Plan, t: number, place: string, at: Vector3): string?
	local act = Shows.act(plan, t)
	local time = left()
	if not act or Shows.hushed(place) or (time and time <= Config.Closing.from) then
		return nil
	end
	local light, far = ShowView.nearest(at, t)
	if light then
		local mutation = S.Acts[light.kind].mutation
		return if far <= S.reach then "Stay in the light!" elseif mutation then "Stand in a light: your pet turns " .. mutation .. "!" else nil
	end
	-- (What a part without lights is about, while it's new.)
	return if #act.lights == 0 and t - act.from < 12 then S.Acts[act.kind].line else nil
end
function ShowAway.line(): { text: string, hot: boolean }?
	return quiet
end

-- Is one of its names up, or just going?
function ShowAway.naming(): boolean
	return os.clock() < named
end

-- `at`: where they are. (`plan`: the one for this place.)
function ShowAway.step(now: number, plan: Shows.Plan?, t: number, place: string, at: Vector3)
	quiet = nil
	if not plan then
		next_ = nil
		return
	end
	local party = ReplicatedStorage:FindFirstChild("Party")
	local this = party and party:GetAttribute("ShowAt")
	if this ~= which then
		which, next_ = this, nil
		table.clear(told)
	end
	names(plan, t, place)
	local n = next_
	if n and os.clock() - n.at > LATE then
		next_ = nil
	elseif n and free(place) then
		next_ = nil
		named = os.clock() + S.Away.title
		Billing.title(n.name, n.line, n.colour, true, S.Away.title)
		Sounds.play(n.sound, { volume = 0.5 })
	end
	local text = doing(plan, t, place, at)
	quiet = if text then { text = text, hot = false } else nil
	-- (Fireworks beyond the walls, for the end of a big one.)
	ShowScene.rockets(now, plan, t, Shows.middle(place), 130)
end
-- They're home: ShowScene has it from here.
function ShowAway.stop()
	quiet, next_ = nil, nil
end

-- What's in the air: round them, but thinner than at home; and in the Domain, where the floor has to be read, only
-- well beyond the edge of it.
function ShowAway.weather(now: number, place: string, eye: CFrame, season: Seasons.Season?)
	local air = ShowView.air()
	if place ~= "domain" then
		Weather.step(now, eye.Position, air or season, if air then 0.5 else 1)
	elseif air then
		local look = eye.LookVector * V(1, 0, 1)
		local way = if look.Magnitude > 0.05 then look.Unit else V(0, 0, -1)
		local to = Shows.middle(place) + way * 190 + V(0, 70, 0)
		Weather.step(now, eye.Position, air, 1, CFrame.lookAt(to, to + way))
	else
		Weather.step(now, eye.Position, nil)
	end
end

-- Something small over their head: what the show has just given them.
function ShowAway.word(text: string, colour: Color3)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		Effects.word(text, root.CFrame.Position + V(0, 5, 0), colour, 34)
		Effects.sparkle(root.CFrame.Position, colour, 16, 14, 0.7)
	end
end

return ShowAway
