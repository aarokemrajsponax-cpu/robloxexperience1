--!strict
-- A new player's first few minutes, made a fuss of. There are five things to do (snatch the cocoon back,
-- open it, pick the money up, ride up and play, get stronger), and each one fills a star at the top of the
-- screen, with a shower of its own where they're standing. Five stars, and Orin has a cocoon for them: that
-- one comes from the server (Services/Bases). This only draws what the save says has been done.

local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Palette = require(ReplicatedStorage.Shared.Palette)
local Effects = require(script.Parent.Parent.Fx.Effects)
local Sounds = require(script.Parent.Parent.Fx.Sounds)
local HomeHud = require(script.Parent.Parent.UI.HomeHud)
local OrinView = require(script.Parent.Parent.Views.OrinView)

local Cheer = {}
Cheer.STARS = 5
-- (Set by Controllers/Home: the last star's in.)
Cheer.full = function() end

local BETWEEN = 0.7 -- seconds from one star to the next, if there's more than one to give
local LINGER = 3.2 -- and how long the full row stays up

-- What's shouted for each, and in what colour. (The first is the raccoon's scene; it does its own shouting.)
local PRAISE: { { say: string?, colour: Color3 } } = {
	{ colour = Palette.Yellow },
	{ say = "YOUR FIRST PET!", colour = Palette.Yellow },
	{ say = "CHA-CHING!", colour = Palette.Gold },
	{ say = "FIRST FIGHT: DONE!", colour = Palette.Blue },
	{ say = "STRONGER!", colour = Palette.Lime },
}

local had: number? = nil -- the stars they've been given on this screen
local lastAt = -math.huge
local skipped = false

-- How many of the five a save has done.
function Cheer.count(save: any): number
	local step: number = save.step
	return if step == 0 then Cheer.STARS elseif step == 1 then (if save.orin.snatched then 1 else 0) else step
end

function Cheer.skip()
	skipped = true
end
-- (For tests.)
function Cheer.reset()
	had, lastAt, skipped = nil, -math.huge, false
end

local function fuss(k: number, at: Vector3)
	local p = PRAISE[k]
	local feet = at - Vector3.new(0, 2.6, 0)
	if p.say then
		Effects.word(p.say, at + Vector3.new(0, 6.2, 0), p.colour, 44)
	end
	Effects.ring(feet, p.colour, 16 + k * 2, 0.55)
	Effects.sparkle(at, p.colour, 18 + k * 6, 18, 1)
	if k == 3 then
		Effects.coins(at - Vector3.new(0, 1, 0), 14)
	elseif k == 5 then
		Effects.column(feet, p.colour, 1.1)
		Effects.burst(at, p.colour, 13, 9)
	end
	if k > 1 then
		Effects.punch(2 + k * 0.6)
	end
end

export type View = {
	now: number,
	save: any,
	at: Vector3?, -- the player
	from: Vector2?, -- ...on the screen
	free: boolean, -- nothing else has the screen
}

-- Every frame at home. Handed back: how many stars to show (nil: no row of them).
function Cheer.step(c: View): number?
	local done = Cheer.count(c.save)
	local shown = had
	if not shown then
		-- (What they'd done before they got here isn't news.)
		had = done
		return if c.save.step ~= 0 then done else nil
	end
	if skipped or done < shown then
		had = done
		return if c.save.step ~= 0 and not skipped then done else nil
	end
	local at = c.at
	if done > shown and c.free and at and c.now - lastAt >= BETWEEN then
		local k = shown + 1
		had, lastAt = k, c.now
		shown = k
		fuss(k, at)
		OrinView.act("Cheer")
		-- (Each star a note higher than the last, as it lands.)
		local view = Workspace.CurrentCamera
		local size = if view then view.ViewportSize else Vector2.new(1280, 720)
		HomeHud.star(c.from or size / 2, k, function()
			Sounds.play("ding", { pitch = 0.94 + k * 0.1 })
			if k == Cheer.STARS then
				Cheer.full()
			end
		end)
	end
	return if c.save.step ~= 0 or c.now - lastAt < LINGER or done > shown then shown else nil
end

return Cheer
