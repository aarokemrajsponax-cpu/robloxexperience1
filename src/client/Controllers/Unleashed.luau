--!strict
-- A pet let out as a giant (Config.Unleash), as it's told to this player: their own meter filling up, who has let one
-- out and what it is, everybody it sends flying, and the wind outside the ring at the end. (Views/GiantView draws the
-- giant, Views/ClosingView the ring; the server decides all of it.)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Short = require(ReplicatedStorage.Shared.Short)
local Effects = require(script.Parent.Parent.Fx.Effects)
local Sounds = require(script.Parent.Parent.Fx.Sounds)
local Hud = require(script.Parent.Parent.UI.Hud)
local Surround = require(script.Parent.Parent.UI.Surround)
local GiantView = require(script.Parent.Parent.Views.GiantView)
local Plates = require(script.Parent.Parent.Views.Plates)
local Caller = require(script.Parent.Caller)
local Poses = require(script.Parent.Poses)
local Tension = require(script.Parent.Tension)

local U = Config.Unleash
local Unleashed = {}

-- Set by Main.
Unleashed.modelOf = function(_id: unknown): Model?
	return nil
end
Unleashed.nameOf = function(model: Model): string
	return model.Name
end
Unleashed.own = function(): Model?
	return nil
end

local FAR = 95 -- studs: a giant let out further off than this is only a line of news
local gustAt = -math.huge

local function rootOf(model: Model?): BasePart?
	local r = if model then model:FindFirstChild("HumanoidRootPart") else nil
	return if r and r:IsA("BasePart") then r else nil
end
local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- What a fighter's pet is, from what the server says about them: which one, and its coat.
function Unleashed.pet(model: Model?): (string?, string?)
	local pet = if model then model:GetAttribute("Pet") else nil
	if type(pet) ~= "string" then
		return nil, nil
	end
	local bits = string.split(pet, ":")
	return if Pets.byId[bits[1]] then bits[1] else nil, if bits[2] and bits[2] ~= "" then bits[2] else nil
end

-- For the button (UI/Hud).
function Unleashed.view(model: Model?, serverNow: number): Hud.Unleash?
	local pet, coat = Unleashed.pet(model)
	if not model or not pet then
		return nil
	end
	local charge, ends = model:GetAttribute("Charge"), model:GetAttribute("Unleashed")
	return {
		pet = pet, coat = coat,
		charge = if type(charge) == "number" then charge / 100 else 0,
		wants = model:GetAttribute("Wants") == true,
		left = if type(ends) == "number" then math.max(0, ends - serverNow) else 0,
		of = U.rise + U.time,
	}
end

-- Why it can't be pressed, if it can't.
function Unleashed.why(v: Hud.Unleash?): string?
	if not v or v.left > 0 then
		return nil
	end
	return if v.charge < 1 then "NOT FULL YET!" elseif v.wants then "YOU'RE NEXT!" else nil
end

-- Who a blow at a place sends flying, this instant, on this screen.
local function throw(by: Model?, at: Vector3, reach: number, time: number, turns: number, serverNow: number)
	for _, model in Plates.fighters() do
		local r = rootOf(model)
		local id = model:GetAttribute("Fighter")
		local bubble, shield = model:GetAttribute("Bubble"), model:GetAttribute("Shield")
		local safe = (type(bubble) == "number" and bubble > serverNow) or (type(shield) == "number" and shield > serverNow)
		if r and model ~= by and type(id) == "string" and not safe and model:GetAttribute("Out") ~= true then
			local gap = flat(r.CFrame.Position - at)
			if gap.Magnitude <= reach then
				Poses.tumble(id, if gap.Magnitude > 0.5 then gap.Unit else Vector3.new(0, 0, 1), time, turns)
				if model == Unleashed.own() then
					Effects.shake(1)
					Effects.punch(1)
					Hud.hurt(0.7)
					Sounds.play("body")
				end
			end
		end
	end
end

Unleashed.on = {} :: { [string]: (e: any, at: Vector3?, own: boolean) -> () }
local ON = Unleashed.on
-- Full. (Everybody's is their own business until they press it.)
function ON.charged(_, at, own)
	if not own then
		return
	end
	Tension.charged(os.clock())
	Caller.call("full")
	Surround.burst(Palette.Orange, 0.6, 0.6)
	Sounds.play("register", { pitch = 1.15 })
	Sounds.play("titanRoar", { pitch = 1.7, volume = 0.35 })
	if at then
		Effects.ring(at - Vector3.new(0, 2.4, 0), Palette.Orange, 16, 0.5)
		Effects.word("UNLEASH READY!", at + Vector3.new(0, 6.6, 0), Palette.Orange, 40)
	end
end
function ON.unleash(e, at, own)
	local model = Unleashed.modelOf(e.who)
	local id, coat = Unleashed.pet(model)
	local pet = if id then Pets.byId[id] else nil
	if not model or not pet or not id then
		return
	end
	local colour = GiantView.colour(id, coat)
	if own then
		Effects.punch(1)
		Surround.burst(colour, 1, 1.2)
		Tension.quiet()
		Caller.call("unleashed")
		return
	end
	local here = rootOf(Unleashed.own())
	local far = if here and at then (here.CFrame.Position - at).Magnitude else math.huge
	if far > FAR then
		Tension.giant(os.clock(), Unleashed.nameOf(model) .. " unleashed " .. Short.one(pet.name) .. "!")
		return
	end
	Caller.call("giant")
	Hud.giant(string.upper(Unleashed.nameOf(model) .. " UNLEASHED " .. Short.one(pet.name) .. "!"), if far < U.reach + 12 then "RUN!" else "Stay away from it!", id, coat, colour)
	Surround.burst(Surround.BAD, if far < U.reach + 12 then 1 else 0.5, 0.9)
	Sounds.play("notice", { pitch = 0.7 })
end
function ON.stomp(e, _, own)
	if typeof(e.at) ~= "Vector3" then
		return
	end
	throw(Unleashed.modelOf(e.who), e.at, tonumber(e.amount) or U.reach, U.flight, 1, Workspace:GetServerTimeNow())
	if own then
		Effects.shake(1.2)
		Effects.punch(1)
	end
end
function ON.swipe(e)
	local model = Unleashed.modelOf(e.who)
	if model and typeof(e.at) == "Vector3" then
		GiantView.swipe(model, e.at, tonumber(e.amount) or U.swipeWarn)
		local mine = rootOf(Unleashed.own())
		if mine and model ~= Unleashed.own() and flat(mine.CFrame.Position - e.at).Magnitude <= U.swipeReach + 3 then
			-- (It's coming down on this player: they've this long to be somewhere else.)
			Effects.word("MOVE!", mine.CFrame.Position + Vector3.new(0, 5.4, 0), Palette.Red, 46)
			Sounds.play("notice", { pitch = 1.2 })
		end
	end
end
function ON.swat(e)
	if typeof(e.at) == "Vector3" then
		throw(Unleashed.modelOf(e.who), e.at, tonumber(e.amount) or U.swipeReach, 0.45, 1, Workspace:GetServerTimeNow())
	end
end
-- Blown back in, from outside the ring.
function ON.gust(_, at, own)
	if not at then
		return
	end
	local inward = if flat(at).Magnitude > 1 then -flat(at).Unit else Vector3.new(0, 0, 1)
	local side = Vector3.new(-inward.Z, 0, inward.X)
	for k = -1, 1 do
		local from = at + side * k * 2.2 - inward * 3 + Vector3.new(0, k * 0.7, 0)
		Effects.streak(from, from + inward * 11, Palette.White, 0.3, 0.3)
	end
	if own then
		Effects.shake(0.35)
		Surround.burst(Surround.BAD, 0.7, 0.5)
		if os.clock() - gustAt > 1.5 then
			gustAt = os.clock()
			Tension.outside(os.clock())
			Sounds.play("swish", { pitch = 0.6 })
		end
	end
end

return Unleashed
