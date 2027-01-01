--!strict
-- A pet let out as a giant (Config.Unleash), as it's told to this player: their own meter filling up, who has let one
-- out and what it is, everybody it sends flying, and the wind outside the ring at the end. (Views/GiantView draws the
-- giant, Views/ClosingView the ring; the server decides all of it.)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Short = require(ReplicatedStorage.Shared.Short)
local Signature = require(ReplicatedStorage.Shared.Signature)
local Blast = require(script.Parent.Parent.Fx.Blast)
local Effects = require(script.Parent.Parent.Fx.Effects)
local Sounds = require(script.Parent.Parent.Fx.Sounds)
local Hud = require(script.Parent.Parent.UI.Hud)
local Surround = require(script.Parent.Parent.UI.Surround)
local GiantView = require(script.Parent.Parent.Views.GiantView)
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
		of = U.rise + U.time[Signature.rank(pet)],
	}
end

-- Why it can't be pressed, if it can't.
function Unleashed.why(v: Hud.Unleash?): string?
	if not v or v.left > 0 then
		return nil
	end
	return if v.charge < 1 then "NOT FULL YET!" elseif v.wants then "YOU'RE NEXT!" else nil
end

-- Everybody a giant's blow has hit (the server says who) goes head over heels, away from `from`, or to where they'll land.
local function throw(hits: unknown, from: Vector3, to: unknown, time: number, turns: number, much: number)
	if type(hits) ~= "table" then
		return
	end
	for k, id in hits :: { unknown } do
		local model = Unleashed.modelOf(id)
		local r = rootOf(model)
		local spot = if type(to) == "table" then (to :: { unknown })[k] else nil
		if r and type(id) == "string" then
			local gap = if typeof(spot) == "Vector3" then flat(spot - r.CFrame.Position) else flat(r.CFrame.Position - from)
			Poses.tumble(id, if gap.Magnitude > 0.5 then gap.Unit else Vector3.new(0, 0, 1), time, turns)
			if model == Unleashed.own() then
				Effects.shake(much)
				Effects.punch(1)
				Hud.hurt(0.5 + much * 0.3)
				Sounds.play("body")
			end
		end
	end
end
-- What it did to one of them, for everybody to see (from Main, in place of a small number).
function Unleashed.hurt(much: number, at: Vector3)
	if much >= 1 then
		Blast.number(much, at + Vector3.new(0, 4.4, 0))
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
		return
	end
	local here = rootOf(Unleashed.own())
	local far = if here and at then (here.CFrame.Position - at).Magnitude else math.huge
	if far > FAR then
		Tension.giant(os.clock(), Unleashed.nameOf(model) .. " unleashed " .. Short.one(pet.name) .. "!")
		return
	end
	local close = far < U.reach[Signature.rank(id)] + 12
	local sign = Signature.of(id).name
	Hud.giant(string.upper(Unleashed.nameOf(model) .. " UNLEASHED " .. Short.one(pet.name) .. "!"), if close then "RUN! " .. sign .. " IS COMING!" else "Watch out for " .. sign .. "!", id, coat, colour)
	Surround.burst(Surround.BAD, if close then 1 else 0.5, 0.9)
	Sounds.play("notice", { pitch = 0.7 })
end
function ON.stomp(e, _, own)
	if typeof(e.at) ~= "Vector3" then
		return
	end
	throw(e.hits, e.at, nil, U.flight, 1, 1)
	if own then
		Effects.shake(1.2)
		Effects.punch(1)
	end
end
-- It's coming down on this player: they've this long to be somewhere else.
local function warn(at: Vector3, words: string)
	Effects.word(words, at + Vector3.new(0, 5.4, 0), Palette.Red, 46)
	Sounds.play("notice", { pitch = 1.2 })
end
function ON.swipe(e)
	local model = Unleashed.modelOf(e.who)
	if model and typeof(e.at) == "Vector3" then
		GiantView.swipe(model, e.at, tonumber(e.amount) or U.swipeWarn)
		local mine, id = rootOf(Unleashed.own()), Unleashed.pet(model)
		if mine and model ~= Unleashed.own() and flat(mine.CFrame.Position - e.at).Magnitude <= U.swipeReach[Signature.rank(id)] + 3 then
			warn(mine.CFrame.Position, "MOVE!")
		end
	end
end
function ON.swat(e)
	if typeof(e.at) == "Vector3" then
		local from = rootOf(Unleashed.modelOf(e.who))
		throw(e.hits, if from then from.CFrame.Position else e.at, nil, 0.45, 1, 0.8)
	end
end
-- The one thing only its kind can do. (Shared/Signature has the rest: where, and when.)
function ON.sign(e, _, own)
	local model = Unleashed.modelOf(e.who)
	local id, coat = Unleashed.pet(model)
	if not model or not id or typeof(e.at) ~= "Vector3" or typeof(e.look) ~= "Vector3" or type(e.seed) ~= "number" then
		return
	end
	local points: { Vector3 }? = if type(e.points) == "table" then e.points else nil
	GiantView.sign(model, e.at, e.look, e.seed, points)
	local rank = Signature.rank(id)
	local s = Signature.of(id)
	local mine = rootOf(Unleashed.own())
	local first = type(e.volley) ~= "number" or e.volley <= 1
	if own then
		if first then
			Hud.giant(s.name .. "!", s.does .. "!", id, coat, GiantView.colour(id, coat))
		end
		return
	end
	local feet = if mine then mine.CFrame.Position else nil
	if not feet then
		return
	end
	local hit = s.hitsAll == true
	for _, strike in Signature.plan(rank, e.at, e.look, e.seed, points).strikes do
		hit = hit or Signature.when(strike, feet, 3) ~= nil
	end
	if first and (hit or flat(feet - e.at).Magnitude < 60) then
		Hud.giant(s.name .. "!", s.says, id, coat, GiantView.colour(id, coat))
	end
	if hit then
		warn(feet, if first then s.name .. "!" else "MOVE!")
		Surround.burst(Surround.BAD, 1, 0.8)
	end
end
function ON.struck(e)
	if typeof(e.at) == "Vector3" then
		local rank = tonumber(e.amount) or 1
		throw(e.hits, e.at, e.points, U.flight, if rank >= 7 then 2 else 1, 0.9 + rank * 0.05)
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
