--!strict
-- A round's surprise, as it's told to this player: the notice before it, and what they see and hear each
-- time something comes of it. (Views/SurpriseView draws it; the server decides all of it.)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Models = require(ReplicatedStorage.Shared.Models.Surprises)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Effects = require(script.Parent.Parent.Fx.Effects)
local Sounds = require(script.Parent.Parent.Fx.Sounds)
local Surround = require(script.Parent.Parent.UI.Surround)
local Herald = require(script.Parent.Parent.UI.Herald)
local SurpriseView = require(script.Parent.Parent.Views.SurpriseView)
local Poses = require(script.Parent.Poses)

local Surprised = {}

-- Set by Main: who's holding what, and how long until a swing just begun lands.
Surprised.modelOf = function(_id: unknown): Model?
	return nil
end
Surprised.landing = function(): number
	return 0
end

local COLOURS: { [string]: Color3 } = { Moth = Palette.Gold, Crown = Palette.Gold, Petals = Palette.Blossom, Dust = Palette.SandLight, Stars = Models.STAR }
local told = 0 -- which one has been announced here, by when it begins
local on_: string? = nil -- what's on

-- What the screen says about it: its name, and how much of it is left (1 to 0; nil till the round ends).
export type News = { kind: string, left: number? }

function Surprised.step(now: number, serverNow: number, state: Instance, calm: boolean): News?
	local kind, from = state:GetAttribute("Surprise"), state:GetAttribute("SurpriseAt")
	local seed, on = state:GetAttribute("SurpriseSeed"), state:GetAttribute("SurpriseOn")
	local about = if type(kind) == "string" then Config.Surprises[kind] else nil
	if type(kind) ~= "string" or type(from) ~= "number" or type(seed) ~= "number" or not about then
		on_ = nil
		SurpriseView.step(now, serverNow, nil, 0, 0, nil, Surprised.modelOf, calm)
		return nil
	end
	on_ = kind
	local left = if about.time then (from + about.time - serverNow) / about.time else nil
	if told ~= from then
		told = from
		-- (Somebody who comes in at the very end of one needn't be told.)
		if not left or left > 0.3 then
			Herald.show({ first = true, title = about.title, line = about.line, colour = COLOURS[kind], icon = about.icon, sound = "revealBig", life = Config.Surprise.warn })
			Surround.burst(COLOURS[kind], 1, 1.3)
		end
	end
	SurpriseView.step(now, serverNow, kind, from, seed, if type(on) == "number" then on else nil, Surprised.modelOf, calm)
	return if left and left <= 0 then nil else { kind = kind, left = if left then math.min(1, left) else nil }
end

function Surprised.clear()
	on_ = nil
	SurpriseView.clear()
end

-- By what has happened. (Main adds these to its own.)
Surprised.on = {} :: { [string]: (e: any, at: Vector3?, own: boolean) -> () }
local ON = Surprised.on

local function place(v: unknown): Vector3?
	return if typeof(v) == "Vector3" then v else nil
end

-- Coins, as the blow lands.
function ON.mothHit(e, _, own)
	local at = place(e.at)
	if not at then
		return
	end
	task.delay(if own then Surprised.landing() else 0.12, function()
		Effects.ring(at, Palette.Gold, if own then 8 else 5, 0.3, CFrame.Angles(math.rad(70), 0.4, 0))
		Effects.bits(at, { Palette.Gold, Models.GOLD, Palette.White }, if own then 7 else 3, 20, 0.55, 0.7)
		if own then
			-- (Past the most it pays, the hits still count.)
			Effects.word(if e.power == "coin" then "+$" .. (Config.Surprises.Moth.coin or 0) else "x" .. (tonumber(e.amount) or 0), at + Vector3.new(0, 2.8, 0), Palette.Gold, 32)
			Sounds.play("coins")
			Sounds.play("body")
			Poses.stop(tostring(e.who), 0.05)
			Effects.punch(0.4)
		else
			Sounds.play("coins", { at = at, volume = 0.6 })
		end
	end)
end
function ON.mothOver(e, _, own)
	local n = tonumber(e.amount) or 0
	Herald.show({
		title = if own then "You hit it the most!" else tostring(e.name) .. " hit it the most!",
		line = n .. (if n == 1 then " hit" else " hits") .. " on the golden moth. +$" .. (Config.Surprises.Moth.best or 0) .. (if own then " for you!" else "."),
		colour = Palette.Gold,
		icon = "Coin",
		sound = if own then "upgrade" else "notice",
		life = 2.8,
	})
end
-- The crown, on a new head.
function ON.crowned(e, at, own)
	local paid = tonumber(e.amount) or 0
	if at then
		Effects.ring(at + Vector3.new(0, 2, 0), Palette.Gold, 14, 0.45)
		Effects.sparkle(at + Vector3.new(0, 6, 0), Palette.Gold, 18, 14, 0.8)
		if own then
			Effects.word(if paid > 0 then "CROWN! +$" .. paid else "CROWN!", at + Vector3.new(0, 5.5, 0), Palette.Gold, 34)
		end
	end
	if own and paid > 0 then
		Sounds.play("coins")
	end
end
-- Up it goes, whoever or whatever it was.
function ON.whirled(e, at, own)
	local from = place(e.at) or at
	local colours = Models.WIND[on_ or ""] or Models.WIND.Dust
	if from then
		Effects.ring(from + Vector3.new(0, 0.6, 0), colours[2], 14, 0.45)
		Effects.bits(from + Vector3.new(0, 1.5, 0), colours, 9, 24, 0.5, 0.7)
		if own then
			Effects.word("WHEEE!", from + Vector3.new(0, 7, 0), Palette.White, 34)
		end
	end
	Sounds.play("dash", if own then nil else { at = from })
end
function ON.blown(e)
	local from, to = place(e.at), place(e.to)
	if from and to then
		local up = Vector3.new(0, 3, 0)
		Effects.streak(from + up, to + up, (Models.WIND[on_ or ""] or { Models.STAR })[1], 1, 0.4)
		Effects.ring(to + Vector3.new(0, 0.4, 0), Palette.White, 9, 0.4)
	end
end
function ON.star(e)
	local at = place(e.at)
	if at then
		SurpriseView.star(at, os.clock(), tonumber(e.amount) or 1)
	end
end
function ON.starLand(e)
	local at = place(e.at)
	if at then
		local across = (Config.Surprises.Stars.reach or 6) * 2
		Effects.ring(at + Vector3.new(0, 0.4, 0), Models.STAR, across, 0.4)
		Effects.bits(at + Vector3.new(0, 1, 0), { Models.STAR, Palette.White }, 6, 24, 0.5, 0.6)
		Sounds.play("landLight", { at = at })
	end
end
function ON.starred(_, at, own)
	if own and at then
		Effects.word("OOF!", at + Vector3.new(0, 4, 0), Models.STAR, 30)
		Effects.shake(0.35)
	end
end

return Surprised
