--!strict
-- What there is to see on Petstagram: photos, and the few seconds round each of them that somebody can tap to
-- see, acted out by the game's own pets and some toy people. Each says what it needs once, and then where
-- everything is at any moment `t` of it (and what's written across it, if anything is). SNAPS says when each
-- photo was taken, and from where.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Bandit = require(ReplicatedStorage.Shared.Models.Bandit)
local Cocoon = require(ReplicatedStorage.Shared.Models.Cocoon)
local Weapon = require(ReplicatedStorage.Shared.Models.Weapon)
local Look = require(script.Parent.Parent.UI.Look)
local Fur = require(script.Parent.Fur)
local Set = require(script.Parent.Set)
local Skin = require(script.Parent.Skin)

local Clips = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local pi, sin, cos, abs, clamp = math.pi, math.sin, math.cos, math.abs, math.clamp
local SOFT: Kit.Look = { shadow = false }

export type Star = { id: string, finish: string? }
export type Act = (t: number, now: number) -> string?
-- Where it's taken: the sky, what's standing about out of focus, and the light.
type Place = { high: Color3, low: Color3, blurs: { { any } }, sun: Color3, shade: Color3, from: Vector3 }
type Film = { long: number, sky: Place, ground: Color3?, make: (world: Instance, star: Star, eye: (from: Vector3, to: Vector3) -> ()) -> Act }

-- Which way: to the right, to the left, to us.
local RIGHT, LEFT, US = -pi / 2, pi / 2, pi
local PET = 0.62 -- how big they are in here
local MAN = 0.64

local function ease(x: number): number
	x = clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
-- How far from `a` to `b` it's got.
local function span(t: number, a: number, b: number): number
	return clamp((t - a) / (b - a), 0, 1)
end
local function at(x: number, y: number, z: number, yaw: number): CFrame
	return CF(x, y, z) * A(0, yaw, 0)
end
-- Thrown up `high` and back down, over as long as `x` goes from 0 to 1.
local function arc(x: number, high: number): number
	return 4 * high * x * (1 - x)
end

-- { across (0 to 1), down (0 to 1), how big, colour, how see-through }
local DAY: Place = { high = rgb(146, 182, 214), low = rgb(226, 232, 228), sun = rgb(255, 244, 222), shade = rgb(150, 156, 168), from = V(-0.55, -1, -0.75), blurs = {
	{ 0.02, 0.4, 0.42, rgb(142, 166, 148), 0.25 }, { 0.3, 0.44, 0.34, rgb(150, 172, 152), 0.3 }, { 0.62, 0.42, 0.38, rgb(140, 164, 146), 0.25 }, { 0.95, 0.4, 0.44, rgb(148, 170, 150), 0.25 },
	{ 0.14, 0.5, 0.3, rgb(98, 128, 92), 0.2 }, { 0.46, 0.53, 0.26, rgb(108, 138, 98), 0.25 }, { 0.8, 0.5, 0.32, rgb(94, 124, 88), 0.2 },
	{ 0.74, 0.16, 0.2, rgb(255, 252, 238), 0.72 },
} }
local DUSK: Place = { high = rgb(104, 98, 138), low = rgb(246, 190, 146), sun = rgb(255, 224, 184), shade = rgb(142, 128, 146), from = V(0.7, -0.8, -0.7), blurs = {
	{ 0.84, 0.34, 0.34, rgb(255, 226, 176), 0.55 }, { 0.84, 0.34, 0.16, rgb(255, 244, 214), 0.35 },
	{ 0.06, 0.46, 0.34, rgb(118, 92, 112), 0.25 }, { 0.34, 0.5, 0.24, rgb(146, 108, 116), 0.3 }, { 0.62, 0.5, 0.24, rgb(158, 116, 116), 0.35 }, { 0.98, 0.48, 0.3, rgb(128, 96, 112), 0.25 },
	{ 0.2, 0.3, 0.07, rgb(255, 214, 150), 0.5 }, { 0.42, 0.36, 0.05, rgb(255, 206, 140), 0.45 }, { 0.12, 0.2, 0.05, rgb(255, 222, 170), 0.6 },
} }
local NIGHT: Place = { high = rgb(17, 19, 36), low = rgb(60, 56, 88), sun = rgb(214, 222, 255), shade = rgb(118, 120, 156), from = V(-0.6, -1, -0.7), blurs = {
	{ 0.1, 0.36, 0.14, rgb(255, 206, 140), 0.6 }, { 0.24, 0.46, 0.09, rgb(255, 190, 122), 0.5 }, { 0.44, 0.4, 0.07, rgb(255, 220, 168), 0.55 }, { 0.72, 0.44, 0.12, rgb(255, 198, 130), 0.6 }, { 0.9, 0.36, 0.09, rgb(168, 190, 255), 0.6 }, { 0.58, 0.3, 0.05, rgb(255, 214, 160), 0.6 },
} }
local ROOM: Place = { high = rgb(196, 178, 156), low = rgb(226, 212, 192), sun = rgb(255, 238, 212), shade = rgb(158, 150, 148), from = V(0.7, -0.9, -0.7), blurs = {
	{ 0.86, 0.22, 0.5, rgb(255, 248, 230), 0.45 }, { 0.2, 0.3, 0.26, rgb(150, 122, 98), 0.35 }, { 0.08, 0.52, 0.34, rgb(128, 104, 88), 0.35 }, { 0.42, 0.24, 0.12, rgb(120, 146, 120), 0.45 },
} }
local ICE: Place = { high = rgb(158, 188, 214), low = rgb(232, 240, 246), sun = rgb(255, 250, 240), shade = rgb(160, 168, 186), from = V(-0.6, -1, -0.7), blurs = {
	{ 0.1, 0.46, 0.4, rgb(190, 208, 224), 0.25 }, { 0.4, 0.5, 0.28, rgb(202, 216, 230), 0.3 }, { 0.88, 0.45, 0.44, rgb(186, 204, 222), 0.25 }, { 0.6, 0.18, 0.2, rgb(255, 255, 255), 0.7 },
} }
local GRASS, SAND, STONE = rgb(106, 134, 74), rgb(212, 192, 152), rgb(136, 126, 130)
local ICY, LAWN, PAVED = rgb(224, 232, 240), rgb(48, 60, 60), rgb(56, 54, 78) -- (and at night)

-- The people: three of them, who turn up again and again.
local GUS = { skin = rgb(236, 190, 150), top = rgb(232, 116, 74), legs = rgb(66, 74, 120), hair = rgb(92, 60, 42) }
local MAY = { skin = rgb(150, 100, 74), top = rgb(250, 206, 84), legs = rgb(80, 68, 120), hair = rgb(36, 28, 38) }
local KIT = { skin = rgb(250, 214, 186), top = rgb(92, 170, 214), legs = rgb(52, 60, 84), hair = rgb(226, 152, 74) }
local function dressed(who: any, ears: string, coat: Color3): any
	local one = table.clone(who)
	one.ears, one.coat = ears, coat
	return one
end

local function cocoon(world: Instance, kind: string, size: number): Set.Prop
	return Set.prop(world, Cocoon.build(kind, CF(), nil).model, size)
end
-- What's under something: dark in the middle of it, and nothing to be seen of its edge.
local function spot(world: Instance, wide: number): (x: number, z: number, up: number?) -> ()
	local rings: { BasePart } = {}
	for k, s in { 1.4, 1.22, 1.04, 0.86, 0.66 } do
		rings[k] = Set.spot(world, wide * s)
	end
	return function(x, z, up)
		for k, part in rings do
			part.CFrame = CF(x, 0.036 + k * 0.006, z) * A(0, 0, pi / 2)
			part.Transparency = 0.91 + clamp((up or 0) * 0.04, 0, 0.09)
		end
	end
end

local FILMS: { [string]: Film } = {}

-- Pets --------------------------------------------------------------------------------------------------

FILMS.zoomies = { long = 6, sky = DAY, ground = GRASS, make = function(world)
	local tabby, pup = Set.pet(world, "tabby", nil, PET), Set.pet(world, "pup", nil, PET)
	local under, below = spot(world, 2), spot(world, 2)
	local stars: { BasePart } = {}
	for k = 1, 3 do
		stars[k] = Kit.ball(world, "Star", 0.28, CF(0, -50, 0), Palette.Yellow, SOFT)
	end
	return function(t, now)
		local round = 4 -- (seconds of going round)
		local x, y, z, yaw, pitch, joy = 0, 0, 0, 0, 0, 0.7
		if t < round then
			local a = t * 6.3
			x, z = cos(a) * 3, sin(a) * 1.9
			yaw = math.atan2(sin(a) * 3, -cos(a) * 1.9)
		else
			-- Straight at us, and it doesn't stop in time.
			local k = span(t, round, round + 0.55)
			x, z = 3 - 2.4 * k, 3 * k
			yaw = US
			local fall = span(t, round + 0.4, round + 0.7)
			pitch, joy = -1.25 * ease(fall), if fall > 0 then 0 else 0.7
			y = arc(fall, 0.6) + fall * 0.5
		end
		Set.pose(pup, at(x, y, z, yaw) * A(pitch, 0, 0), now, joy)
		Set.pose(tabby, at(0, 0, 0, US), now, 0, V(x, 1, z))
		under(0, 0)
		below(x, z, y)
		for k, s in stars do
			local a = now * 5 + k / 3 * 2 * pi
			s.CFrame = if t > round + 0.75 then CF(x + cos(a) * 0.9, 2.5, z + sin(a) * 0.5) else CF(0, -50, 0)
		end
		return if t > round + 0.8 then "worth it" else nil
	end
end }

FILMS.sneeze = { long = 6, sky = DAY, ground = GRASS, make = function(world)
	local h = Set.pet(world, "hamster", nil, PET)
	local under = spot(world, 2)
	local puffs: { BasePart } = {}
	for k = 1, 5 do
		puffs[k] = Kit.ball(world, "Puff", 0.6, CF(0, -50, 0), Palette.White, { shadow = false, fade = 0.2 })
	end
	return function(t, now)
		local back = (ease(span(t, 0.7, 1)) + ease(span(t, 1.3, 1.6)) + ease(span(t, 1.9, 2.3))) / 3
		local go = span(t, 2.45, 3.3)
		local home = ease(span(t, 4.1, 5.6))
		local x, y, z, turn, joy, yaw = 0, 0, 1.4, back * 0.55, 0, US
		if go > 0 and home == 0 then
			z, y, turn = 1.4 - 46 * go, arc(go, 5) + go * 4, go * 14
		elseif home > 0 then
			-- (Back on foot, as if nothing had happened.)
			x, z, turn, joy, yaw = 7 * (1 - home), 1.4, 0, if home < 1 then 0.6 else 0, if home < 0.97 then LEFT else US
		end
		Set.pose(h, at(x, y, z, yaw) * CF(0, 1, 0) * A(turn, 0, 0) * CF(0, -1, 0), now, joy)
		under(x, if go > 0 and home == 0 then -90 else z, y)
		for k, p in puffs do
			local a = span(t, 2.42, 3.1)
			local s = 0.4 + a * 1.4
			p.Size = V(s, s, s)
			p.Transparency = 0.15 + a * 0.85
			p.CFrame = if a > 0 and a < 1 then CF(sin(k * 2.4) * a * 2, 1.4 + cos(k * 2.4) * a * 1.4, 2.6 + a * 2.5) else CF(0, -50, 0)
		end
		return if t > 0.7 and t < 1.3 then "ah..." elseif t >= 1.3 and t < 2.42 then "ah... AH..." elseif t >= 2.42 and t < 4 then "CHOO" else nil
	end
end }

FILMS.bowling = { long = 5.2, sky = ICE, ground = ICY, make = function(world)
	local p = Set.pet(world, "penguin", nil, PET)
	local under = spot(world, 2.4)
	local pins: { { prop: Set.Prop, x: number, z: number, by: Vector3, spin: number } } = {}
	for row = 0, 2 do
		for k = 0, row do
			local m = Kit.model(nil, "Pin")
			Kit.egg(m, "Foot", V(0.62, 1.2, 0.62), CF(0, 0.58, 0), Palette.White, SOFT)
			Kit.ball(m, "Top", 0.44, CF(0, 1.28, 0), Palette.White, SOFT)
			Kit.cylinder(m, "Band", 0.36, 0.12, CF(0, 1.04, 0), Palette.Red, SOFT)
			local z = (k - row / 2) * 0.95
			table.insert(pins, { prop = Set.prop(world, m, 1.1), x = 1 + row * 0.7, z = z, by = V(1.4 + (k * 7 + row * 3) % 4, 5 + (k + row * 2) % 3 * 1.6, z * 3 + 0.6), spin = 5 + (row + k) * 1.7 })
		end
	end
	return function(t, now)
		local k = span(t, 0.5, 1.7)
		local x = -8.4 + 9.2 * k + 0.7 * ease(span(t, 1.7, 2.6))
		local up = ease(span(t, 2.9, 3.3))
		-- (On its front, all the way; then up, and a bow.)
		Set.pose(p, at(x, 0.62 * (1 - up), 0, RIGHT + (US - RIGHT) * up) * A(-1.42 * (1 - up), 0, 0) * CF(0, -0.9 * (1 - up), 0), now, if up >= 1 then 1 else 0)
		under(x, 0)
		for _, pin in pins do
			local f = math.max(0, t - 1.6 - (pin.x - 1) * 0.07)
			local y = math.max(0.3, pin.by.Y * f - 7 * f * f)
			local still = math.min(f, 0.85)
			Set.move(pin.prop, if f > 0 then CF(pin.x + pin.by.X * still, y, pin.z + pin.by.Z * still) * A(pin.spin * still, 0, -pin.spin * still) else CF(pin.x, 0, pin.z))
		end
		return if t > 1.7 and t < 4.6 then "STRIKE" else nil
	end
end }

FILMS.shelf = { long = 7.4, sky = ROOM, make = function(world, _, eye)
	Kit.block(world, "Shelf", V(9, 0.5, 3), CF(-2.6, -0.25, 0), Palette.Wood, SOFT)
	Kit.block(world, "Lip", V(9.1, 0.16, 3.1), CF(-2.6, 0.02, 0), Palette.shade(Palette.Wood, 0.14), SOFT)
	Kit.block(world, "Wall", V(30, 0.3, 0.3), CF(0, -2.6, -4), Palette.shade(Palette.Wood, 0.3), SOFT)
	local tabby = Set.pet(world, "tabby", nil, PET)
	local c = cocoon(world, "Rare", 0.52)
	local under, below = spot(world, 2), spot(world, 1.3)
	eye(V(0.4, 2, 13), V(0.4, 1.1, 0))
	return function(t, now)
		-- Three nudges, and a look at us after each.
		local n1, n2, n3 = ease(span(t, 0.9, 1.15)), ease(span(t, 2.7, 2.95)), ease(span(t, 4.5, 4.7))
		local x = 0.2 + n1 * 0.75 + n2 * 0.75
		local cat = -1.5 + n1 * 0.75 + n2 * 0.75 + n3 * 0.5
		local fall = math.max(0, t - 4.62)
		local looks = (t > 1.3 and t < 2.4) or (t > 3.1 and t < 4.2) or t > 5
		local push = sin(span(t, 0.9, 1.3) * pi) + sin(span(t, 2.7, 3.1) * pi) + sin(span(t, 4.5, 4.9) * pi)
		Set.pose(tabby, at(cat, 0.1, 0, if looks then US + 0.25 else RIGHT) * A(-push * 0.24, 0, 0), now, 0)
		Set.move(c, CF(x + math.min(fall, 0.6) * 1.8, 1.12 - 13 * fall * fall, 0) * A(0, 0, -fall * 4.4))
		under(cat, 0)
		below(if fall > 0.08 then 90 else x, 0)
		return if t > 1.2 and t < 2.5 then "Tabby." elseif t > 3 and t < 4.4 then "Tabby, no." elseif t >= 4.5 and t < 5.3 then "TABBY" else nil
	end
end }

FILMS.ducks = { long = 8.4, sky = DAY, ground = GRASS, make = function(world)
	local row: { { p: Set.Puppet, under: any } } = {}
	for k = 1, 4 do
		row[k] = { p = Set.pet(world, "duck", nil, if k == 1 then 0.7 else 0.36), under = spot(world, if k == 1 then 2 else 1) }
	end
	return function(t, now)
		for k, d in row do
			local x = -6.4 + t * 2.1 - (if k == 1 then 0 else 0.7 + (k - 1) * 1.25)
			local roll, joy = 0, 0.42
			if k == 4 then
				-- The last one drops off on the way.
				local nod, wake = span(t, 3.9, 4.2), span(t, 5.7, 6)
				local behind = -6.4 + 3.9 * 2.1 - 4.45
				if t > 3.9 then
					x = behind + math.max(0, t - 6) * 6.4
					roll = ease(nod) * (1 - ease(wake)) * 1.45
					joy = if t > 6 then 0.7 else 0
				end
			end
			Set.pose(d.p, at(x, 0, 0, RIGHT) * A(0, 0, roll), now, joy)
			if k == 4 then
				Set.shut(d.p, if t > 3.7 and t < 5.7 then 1 else 0, -1)
			end
			d.under(x, 0)
		end
		return if t > 4.3 and t < 5.7 then "zzz" elseif t > 5.9 and t < 7.8 then "WAIT" else nil
	end
end }

FILMS.lamp = { long = 4.8, sky = NIGHT, ground = LAWN, make = function(world)
	Kit.cylinder(world, "Post", 0.3, 4.4, CF(1.3, 2.2, 0), rgb(40, 40, 70), SOFT)
	Kit.cylinder(world, "Foot", 1.1, 0.3, CF(1.3, 0.15, 0), rgb(40, 40, 70), SOFT)
	local bulb = Kit.ball(world, "Bulb", 1.5, CF(1.3, 4.6, 0), rgb(255, 232, 160), { material = Enum.Material.Neon, shadow = false })
	Kit.ball(world, "Shine", 2.7, CF(1.3, 4.6, 0), rgb(255, 226, 150), { material = Enum.Material.Neon, shadow = false, fade = 0.84 })
	local moth = Set.pet(world, "lunamoth", nil, PET, true)
	return function(t, now)
		-- Bonk, every 1.2 seconds.
		local k = (t / 1.2) % 1
		local off = if k < 0.72 then 1 - ease(k / 0.72) else ease((k - 0.72) / 0.28)
		local hit = k > 0.7 and k < 0.8
		Set.pose(moth, at(-1.6 - off * 2.2 + 0.62, 1.7 + sin(t / 1.2 * 2 * pi) * 0.3, 0.5, RIGHT - 0.5) * A(if k > 0.72 then 0.4 * off else -0.2, 0, 0), now, 0.6)
		bulb.CFrame = CF(1.3 + (if hit then 0.14 else 0), 4.6, 0)
		return if k > 0.7 or k < 0.12 and t > 0.3 then "bonk" else nil
	end
end }

FILMS.bin = { long = 7, sky = DUSK, ground = STONE, make = function(world)
	local metal = rgb(132, 142, 164)
	for k = 0, 11 do
		local a = k / 12 * 2 * pi
		Kit.block(world, "Side", V(0.92, 2.3, 0.16), CF(cos(a) * 1.55, 1.15, sin(a) * 1.55) * A(0, pi / 2 - a, 0), Palette.shade(metal, if k % 2 == 0 then 0 else -0.12), SOFT)
	end
	Kit.cylinder(world, "Floor", 3, 0.2, CF(0, 0.5, 0), rgb(30, 30, 50), SOFT)
	local ring = Kit.model(nil, "Lid")
	Kit.cylinder(ring, "Lid", 3.5, 0.24, CF(), metal, SOFT)
	Kit.egg(ring, "Dome", V(3.2, 0.8, 3.2), CF(0, 0.12, 0), Palette.shade(metal, 0.12), SOFT)
	Kit.block(ring, "Handle", V(0.9, 0.2, 0.24), CF(0, 0.6, 0), Palette.shade(metal, -0.3), SOFT)
	local lid = Set.prop(world, ring, 1)
	local r = Set.pet(world, "raccoon", nil, PET)
	local head, body = Bandit.wear(r.view.model :: any, CF(), PET)
	Set.wear(r, head, "head")
	Set.wear(r, body)
	local c = cocoon(world, "Epic", 0.42)
	local under = spot(world, 3.8)
	return function(t, now)
		local one, two = ease(span(t, 1, 1.3)) * (1 - ease(span(t, 2.9, 3.05))), ease(span(t, 4.1, 4.35)) * (1 - ease(span(t, 6.1, 6.25)))
		local up = one + two
		local shake = if (t > 0.3 and t < 0.9) or (t > 3.4 and t < 4) then sin(t * 60) * 0.05 else 0
		local look = sin(span(t, 1.4, 2.8) * 2 * pi) * 0.8
		Set.pose(r, at(shake, -0.5 + up * 1.35, 0, US + look * (if two > 0 then 0 else 1)), now, 0)
		Set.move(lid, CF(shake, 2.42 + up * 1.36, 0) * A(up * 0.14, now * 0, shake * 2 + up * 0.1))
		Set.move(c, if two > 0 then CF(0.95, 1.2 + two * 1.5, 1.05) * A(0, 0, -0.3) else CF(0, -50, 0))
		under(0, 0)
		return if one > 0.9 and t > 1.5 then "there's nobody in here" elseif two > 0.9 then "still nobody" else nil
	end
end }

FILMS.dance = { long = 8, sky = NIGHT, make = function(world, star)
	local tiles: { BasePart } = {}
	for x = -2, 2 do
		for z = -1, 1 do
			table.insert(tiles, Kit.block(world, "Tile", V(1.72, 0.3, 1.72), CF(x * 1.8, -0.15, z * 1.8), Palette.White, SOFT))
		end
	end
	local pet = Set.pet(world, star.id, star.finish, PET * 1.15)
	local under = spot(world, 2.4)
	local ON, OFF = { rgb(236, 206, 150), rgb(176, 160, 206), rgb(150, 182, 206) }, rgb(38, 38, 50)
	return function(t, now)
		local beat = math.floor(t * 2)
		for k, tile in tiles do
			tile.Color = if (k * 5 + beat * 3) % 4 == 0 then ON[(k + beat) % 3 + 1] else OFF
		end
		local spin = ease(span(t % 4, 3, 3.8)) * 2 * pi
		local lean = sin(t * 2 * pi) * 0.16
		local up = abs(sin(t * 2 * pi)) * 0.5
		Set.pose(pet, at(sin(t * pi) * 0.7, up, 0, US + spin) * A(0, 0, lean), now, 0.05)
		under(sin(t * pi) * 0.7, 0, up)
		return nil
	end
end }

-- People being pets -------------------------------------------------------------------------------------

-- Down on hands and knees.
local function crawl(s: number, nod: number): Set.Pose
	local a = sin(s) * 0.4
	return { torso = A(-1.22, 0, 0), head = A(1.05 + nod, 0, 0), armL = A(1.22 + a, 0, 0), armR = A(1.22 - a, 0, 0), legL = A(-1.3 + a * 0.3, 0, 0), legR = A(-1.3 - a * 0.3, 0, 0) }
end

FILMS.goodboy = { long = 6.4, sky = DAY, ground = GRASS, make = function(world)
	local gus = Set.person(world, MAN, dressed(GUS, "pup", rgb(176, 122, 74)))
	local pup = Set.pet(world, "pup", nil, PET)
	local under, below = spot(world, 2), spot(world, 3)
	return function(t, now)
		local x = -1.9 + ease(span(t, 0, 1.4)) * 0.5
		local bark = if (t > 1.7 and t < 2) or (t > 2.2 and t < 2.5) then 0.35 else 0
		local pose = crawl(if t < 1.4 then t * 9 else 0, bark)
		pose.tail = A(0, sin(now * 16) * 0.6, 0)
		Set.stand(gus, at(x, -0.32 + bark * 0.4, 0.2, RIGHT - 0.45), pose)
		below(x, 0.2)
		-- (It looks at him. It looks at us. It leaves.)
		local off = ease(span(t, 4.4, 6.2)) * 2.7
		local yaw = if t < 3 then LEFT + 0.35 elseif t < 4.3 then US else RIGHT
		Set.pose(pup, at(1.7 + off * 1.6, 0, 0, yaw), now, if t > 4.4 then 0.4 else 0)
		under(1.7 + off * 1.6, 0)
		return if t > 1.7 and t < 2.7 then "bork bork" else nil
	end
end }

FILMS.bunnies = { long = 7, sky = DAY, ground = GRASS, make = function(world, _, eye)
	local spots = { -3.3, -1.1, 3.3 }
	local real: { Set.Puppet } = {}
	local unders = {}
	for k = 1, 3 do
		real[k] = Set.pet(world, "bunny", nil, PET)
		unders[k] = spot(world, 1.8)
	end
	local may = Set.person(world, MAN * 0.86, dressed(MAY, "bunny", rgb(244, 240, 246)))
	local under = spot(world, 2)
	eye(V(0, 3.4, 16.5), V(0, 1.7, 0))
	return function(t, now)
		-- Everybody hops, until they notice.
		local up = abs(sin(t * 2.6 * pi / 1.2))
		for k, p in real do
			local stop = t > 3
			local yaw = US
			if stop then
				yaw = US + (if spots[k] < 1.1 then -1.15 else 1.15) * ease(span(t, 3 + k * 0.16, 3.2 + k * 0.16)) * (if spots[k] < 1.1 then -1 else -1)
			end
			Set.pose(p, at(spots[k], if stop then 0 else up * 0.7, 0, yaw), now, 0)
			unders[k](spots[k], 0, if stop then 0 else up)
		end
		local mine = if t < 4.2 then up else 0
		local turn = 0
		Set.stand(may, at(1.1, mine * 0.7 - 0.18, 0, US), {
			torso = A(-0.12, 0, 0), head = A(0, turn, 0),
			armL = A(1.5, 0, 0.3), armR = A(1.5, 0, -0.3), -- (paws up)
			legL = A(0.25 - mine * 0.25, 0, 0), legR = A(0.25 - mine * 0.25, 0, 0),
		})
		under(1.1, 0, mine)
		return if t > 4.5 then "they know" else nil
	end
end }

FILMS.egg = { long = 6, sky = DUSK, ground = SAND, make = function(world)
	local c = cocoon(world, "Common", 0.78)
	local kit = Set.person(world, MAN, KIT)
	local under = spot(world, 2.6)
	return function(t, now)
		-- (All there is to see of them is their feet.)
		local x, tip, s = -8.4 + math.min(t, 2.6) * 2.7, 0, 0
		if t < 2.6 then
			s = 0.8
		end
		local trip = ease(span(t, 2.6, 2.95))
		tip = -1.5 * trip
		local pose = Set.run(t * 15, s)
		if t > 3.4 then
			pose = Set.run(t * 20, 0.6 * (1 - span(t, 5, 5.4)))
		end
		local here = CF(x, 0, 0) * A(0, 0, tip) * CF(0, 0.02, 0)
		Set.stand(kit, here * CF(0, -0.1, 0) * A(0, RIGHT - 0.5, 0), pose)
		for _, l in kit.limbs do
			if l.limb ~= "legL" and l.limb ~= "legR" then
				l.part.Transparency = 1
			end
		end
		Set.move(c, here * CF(0, 2.35 + abs(sin(t * 15)) * 0.1 * s, 0) * A(0, RIGHT, sin(t * 15) * 0.08 * s))
		under(x - tip * 0.8, 0)
		return if t > 3.5 then "hatching any minute now" else nil
	end
end }

-- Fights over cocoons -----------------------------------------------------------------------------------

FILMS.tug = { long = 7, sky = DUSK, ground = STONE, make = function(world)
	local gus, may = Set.person(world, MAN, GUS), Set.person(world, MAN, MAY)
	local c = cocoon(world, "Legendary", 0.5)
	local r = Set.pet(world, "raccoon", nil, PET)
	local head, body = Bandit.wear(r.view.model :: any, CF(), PET)
	Set.wear(r, head, "head")
	Set.wear(r, body)
	local a, b, u = spot(world, 2), spot(world, 2), spot(world, 1.8)
	return function(t, now)
		local free = t > 3.5
		local sway = if free then 0 else sin(t * 5.4) * 0.45 * math.min(1, t * 2)
		local down = ease(span(t, 3.5, 3.85))
		for k, p in { gus, may } do
			local side = if k == 1 then -1 else 1
			local x = side * (1.75 + down * 1.1) + sway
			local lean = 0.34 + side * sway * 0.5
			local pose: Set.Pose = { torso = A(lean + down * 0.3, 0, 0), armL = A(1.75 - down * 2.2, 0, 0), armR = A(1.75 - down * 2.2, 0, 0), legL = A(0.5 + down * 1, 0, 0), legR = A(-0.1 + down * 1.6, 0, 0), head = A(-lean * 0.6, 0, 0) }
			-- (Afterwards they sit there and look at one another.)
			Set.stand(p, at(x, -down * 1.02, 0, if k == 1 then RIGHT else LEFT), pose);
			(if k == 1 then a else b)(x, 0)
		end
		local come = ease(span(t, 2.4, 3.3))
		local go = ease(span(t, 3.9, 6.4))
		local rx, rz = if go > 0 then go * 8 else 0, -3.4 + come * 4.7
		local got = t > 3.45
		Set.pose(r, at(rx, 0, rz, if go > 0 then RIGHT else US), now, if go > 0 and go < 1 then 0.45 else (if come > 0 and come < 1 then 0.4 else 0))
		u(rx, rz)
		Set.move(c, if got then CF(rx, 3 + math.max(0, sin(t * 9)) * 0.1, rz) * A(0, 0, 0) else CF(sway, 1.95, 0.05) * A(0, 0, pi / 2 + sin(t * 17) * 0.05))
		return if t < 2.4 then "MINE" elseif t > 3.9 and t < 6.6 then "thanks, team" else nil
	end
end }

FILMS.trout = { long = 5.6, sky = DAY, ground = SAND, make = function(world, _, eye)
	eye(V(0, 3.4, 16), V(0, 2.5, 0))
	local kit, may = Set.person(world, MAN, KIT), Set.person(world, MAN, MAY)
	local c = cocoon(world, "Epic", 0.5)
	local fish = Set.prop(world, Weapon.build("Trout", CF(), nil), 0.62)
	local a, b = spot(world, 2), spot(world, 2)
	-- (The ground goes by; they stay where they are.)
	local marks: { BasePart } = {}
	for k = 1, 6 do
		marks[k] = Kit.egg(world, "Mark", V(1.5, 0.12, 0.5), CF(), Palette.shade(SAND, -0.12), SOFT)
	end
	return function(t, now)
		local hit = 2.3
		local gone = if t < hit then t * 9 else hit * 9 + 9 * math.min(t - hit, 0.8) * 0.6
		for k, m in marks do
			m.CFrame = CF((k * 3 - gone) % 18 - 9, 0.02, (k % 3 - 1) * 2)
		end
		-- The one with it, arms up, running for it.
		local fly = span(t, hit, hit + 1.1)
		local pose = Set.run(t * 16, 0.95)
		pose.armL, pose.armR = A(2.95, 0, 0.12), A(2.95, 0, -0.12)
		local here = at(1.7 + fly * 6, arc(fly * 0.62, 6), -fly * 2, RIGHT) * CF(0, 1.8, 0) * A(fly * -13, fly * 5, 0) * CF(0, -1.8, 0)
		Set.stand(kit, here, pose)
		a(1.7 + fly * 6, -fly * 2, fly * 4)
		-- The one with the fish.
		local x = -2.9 + ease(span(t, 0.6, hit - 0.1)) * 2.1
		local chase = Set.run(t * 16, if t < hit + 0.5 then 0.95 else 0.95 * (1 - span(t, hit + 0.5, hit + 0.9)))
		local wind = ease(span(t, hit - 0.5, hit - 0.16))
		local swing = ease(span(t, hit - 0.12, hit + 0.06))
		local caught = t > hit + 0.95
		chase.armR = A(1.2 + wind * 1.7 - swing * 2.2, 0, 0)
		chase.armL = if t > hit + 0.5 then A(2.95, 0, 0.1) else chase.armL
		local her = at(x, 0, 0.3, if caught then RIGHT - 1 else RIGHT)
		Set.stand(may, her, chase)
		b(x, 0.3)
		local hand: BasePart? = nil
		for _, l in may.limbs do
			if l.limb == "armR" and l.part.Name == "Arm" then
				hand = l.part
			end
		end
		if hand then
			Set.move(fish, hand.CFrame * CF(0, -0.36, 0) * A(-1.75, 0, 0))
		end
		-- It goes straight up, and comes down where she's put her other hand.
		local up = span(t, hit, hit + 0.95)
		local spot_ = if t < hit then V(1.7, 4.05 + abs(sin(t * 16)) * 0.1, 0) else V(1.7, 4.05, 0):Lerp(V(x + 0.1, 4.05, 0.7), up) + V(0, arc(up, 1.7), 0)
		Set.move(c, CF(spot_) * A(0, 0, up * 2 * pi))
		return if t > hit - 0.02 and t < hit + 0.9 then "SPLAT" else nil
	end
end }

FILMS.chase = { long = 6, sky = DUSK, ground = GRASS, make = function(world, _, eye)
	local cast = { GUS, MAY, KIT, { skin = rgb(198, 146, 108), top = rgb(126, 98, 200), legs = rgb(44, 44, 66), hair = rgb(60, 44, 40) } }
	local people: { Set.Person } = {}
	local unders = {}
	for k, look in cast do
		people[k] = Set.person(world, MAN * 0.86, look)
		unders[k] = spot(world, 1.7)
	end
	local c = cocoon(world, "Mythic", 0.46)
	eye(V(0, 7.2, 17), V(0, 1.75, 0))
	return function(t, now)
		-- Round and round; then the one in front has had enough.
		local turn = 2.9
		local way = if t < turn then 1 elseif t < turn + 0.5 then 0 else -1
		local far = if t < turn then t elseif t < turn + 0.5 then turn else turn - (t - turn - 0.5)
		for k, p in people do
			local a = far * 2.5 - (k - 1) * 0.72
			local x, z = cos(a) * 2.9, sin(a) * 2.1
			local yaw = math.atan2(sin(a) * 2.9, -cos(a) * 2.1) + (if way < 0 or (way == 0 and k == 1) then pi else 0)
			local pose = Set.run(t * 15 + k, if way == 0 then 0 else 0.95)
			if k == 1 then
				pose.armL, pose.armR = A(2.95, 0, 0.12), A(2.95, 0, -0.12)
				Set.move(c, CF(x, 3.55 + abs(sin(t * 15)) * 0.08, z))
			elseif way ~= -1 then
				pose.armL, pose.armR = A(1.5, 0, 0), A(1.5, 0, 0)
			else
				pose.armL, pose.armR = A(2.9, 0, 0.5 + sin(t * 20) * 0.3), A(2.9, 0, -0.5 - sin(t * 20) * 0.3)
			end
			Set.stand(p, at(x, 0, z, yaw), pose)
			unders[k](x, z)
		end
		return if way == 0 then "..." elseif way < 0 then "NEW PLAN" else nil
	end
end }

-- Tips --------------------------------------------------------------------------------------------------

FILMS.shove = { long = 4.6, sky = DUSK, ground = STONE, make = function(world, _, eye)
	local gus = Set.person(world, MAN, GUS)
	local c = cocoon(world, "Legendary", 0.5)
	local others = { Set.person(world, MAN * 0.94, MAY), Set.person(world, MAN * 0.94, KIT) }
	local ring: { BasePart } = {}
	for k = 1, 20 do
		ring[k] = Kit.block(world, "Wave", V(0.5, 0.14, 0.24), CF(0, -50, 0), Palette.Yellow, { material = Enum.Material.Neon, shadow = false })
	end
	local a, b, d = spot(world, 2), spot(world, 2), spot(world, 2)
	eye(V(0, 5, 16), V(0, 2.3, 0))
	return function(t, now)
		local go = 1.7
		local wave = span(t, go, go + 0.45)
		local fly = span(t, go + 0.06, go + 0.95)
		local still = Set.run(0, 0)
		still.armL, still.armR = A(2.95, 0, 0.12), A(2.95, 0, -0.12)
		Set.stand(gus, at(0, 0, 0, US), still)
		Set.move(c, CF(0, 4.05, 0))
		a(0, 0)
		for k, p in others do
			local side = if k == 1 then -1 else 1
			local come = ease(span(t, 0, go))
			local x = side * (5 - come * 3.2 + ease(fly) * 4.4)
			local pose = if fly > 0 then { torso = A(0.3, 0, 0), armL = A(1.9, 0, 0), armR = A(1.9, 0, 0), legL = A(1.1, 0, 0), legR = A(0.8, 0, 0) } :: Set.Pose else Set.run(t * 15 + k, 0.9)
			Set.stand(p, at(x, arc(fly, 1.5) - fly * 1.02, 0.4, if k == 1 then RIGHT else LEFT), pose);
			(if k == 1 then b else d)(x, 0.4)
		end
		for k, p in ring do
			local w = k / #ring * 2 * pi
			local r = 0.8 + wave * 4
			p.CFrame = if wave > 0 and wave < 1 then CF(cos(w) * r, 1.4, sin(w) * r) * A(0, pi / 2 - w, 0) else CF(0, -50, 0)
			p.Size = V(r * 0.34, 0.16, 0.3)
			p.Transparency = wave * 0.8
		end
		return if t > go and t < go + 1.4 then "SHOVE" else nil
	end
end }

FILMS.asleep = { long = 4, sky = NIGHT, ground = PAVED, make = function(world, star)
	Kit.cylinder(world, "Cushion", 4, 0.5, CF(0, 0.25, 0), rgb(150, 112, 220), SOFT)
	Kit.egg(world, "Soft", V(4.2, 1, 4.2), CF(0, 0.42, 0), rgb(168, 130, 232), SOFT)
	local moon = Kit.ball(world, "Moon", 1.5, CF(3, 5.4, -6), rgb(255, 244, 204), { material = Enum.Material.Neon, shadow = false })
	moon.Parent = world
	local pet = Set.pet(world, star.id, star.finish, PET * 1.1)
	local coins: { BasePart } = {}
	for k = 1, 4 do
		coins[k] = Kit.cylinder(world, "Coin", 0.8, 0.18, CF(0, -50, 0), Palette.Gold, SOFT)
	end
	return function(t, now)
		Set.pose(pet, at(0, 0.75, 0, US - 0.4) * A(-0.1 + sin(now * 1.6) * 0.03, 0, 0.12), now * 0.5, 0)
		Set.shut(pet, 1, -1)
		for k, c in coins do
			local x = (t / 4 * 2 + k / 4) % 1
			c.CFrame = CF((k - 2.5) * 1.5, 2.6 + x * 3, 0.6) * A(0, now * 4 + k, pi / 2) * A(0, pi / 2, 0)
			c.Transparency = clamp((x - 0.6) / 0.4, 0, 1)
		end
		return "zzz"
	end
end }

FILMS.fuse = { long = 5, sky = NIGHT, ground = PAVED, make = function(world)
	local three: { Set.Puppet } = {}
	local unders = {}
	for k = 1, 3 do
		three[k] = Set.pet(world, "tabby", nil, PET * 0.86)
		unders[k] = spot(world, 1.7)
	end
	local gold = Set.pet(world, "tabby", "Gold", PET * 1.2)
	local flash = Kit.ball(world, "Flash", 1, CF(0, -50, 0), rgb(255, 246, 214), { material = Enum.Material.Neon, shadow = false })
	local under = spot(world, 2.4)
	return function(t, now)
		local k_ = ease(span(t, 1.3, 1.9))
		local done = t > 1.95
		for k, p in three do
			local a = (k - 1) / 3 * 2 * pi + k_ * 5 + 0.5
			local r = 2.6 * (1 - k_)
			Set.pose(p, if done then CF(0, -50, 0) else at(cos(a) * r, k_ * 1.2, sin(a) * r * 0.6, US), now, if t < 1.2 then 0 else 0.6)
			unders[k](if done then 90 else cos(a) * r, sin(a) * r * 0.6, k_ * 3)
		end
		local f = span(t, 1.75, 2.35)
		local s = sin(f * pi) * 6
		flash.Size = V(s, s, s):Max(Vector3.one * 0.05)
		flash.Transparency = 0.15 + f * 0.7
		flash.CFrame = if f > 0 and f < 1 then CF(0, 1.8, 0.4) else CF(0, -50, 0)
		Set.pose(gold, if done then at(0, 0, 0, US + math.max(0, 1 - span(t, 1.95, 2.7)) * 5) else CF(0, -50, 0), now, if done and t < 3.6 then 1 else 0)
		under(if done then 0 else 90, 0)
		return if t < 1.2 then "3 the same" elseif t > 2.3 then "1 GOLDEN" else nil
	end
end }

FILMS.friends = { long = 5, sky = DAY, ground = GRASS, make = function(world)
	local gus, kit = Set.person(world, MAN, GUS), Set.person(world, MAN, KIT)
	local bear, fox = Set.pet(world, "bear", nil, PET * 0.7), Set.pet(world, "fox", nil, PET * 0.7)
	local a, b, d, e = spot(world, 2), spot(world, 2), spot(world, 1.4), spot(world, 1.4)
	local star = Kit.ball(world, "Clap", 0.6, CF(0, -50, 0), Palette.Yellow, { material = Enum.Material.Neon, shadow = false })
	return function(t, now)
		local run = ease(span(t, 0.2, 1.5))
		local jump = span(t, 1.5, 2.2)
		local x = 5.2 - run * 4.05
		for k, p in { gus, kit } do
			local side = if k == 1 then -1 else 1
			local pose = Set.run(t * 14, if run < 1 then 0.9 else 0)
			if jump > 0 and jump < 1 then
				(pose :: any)[if k == 1 then "armL" else "armR"] = A(2.3, 0, 0)
			end
			Set.stand(p, at(side * x, arc(jump, 1.1), 0, if t > 2.4 then US else (if k == 1 then RIGHT else LEFT)), pose);
			(if k == 1 then a else b)(side * x, 0, arc(jump, 1.1))
		end
		local s = sin(span(t, 1.8, 2.15) * pi)
		star.Size = (Vector3.one * s * 1.3):Max(Vector3.one * 0.05)
		star.CFrame = if s > 0.01 then CF(0, 4.2, 0) else CF(0, -50, 0)
		for k, p in { bear, fox } do
			local side = if k == 1 then -1 else 1
			local px = side * (x + 1.9)
			Set.pose(p, at(px, 0, 0.8, if t > 1.5 then US else (if k == 1 then RIGHT else LEFT)), now, if t < 1.5 then 0.6 elseif t < 3.8 then 1 else 0);
			(if k == 1 then d else e)(px, 0.8)
		end
		return if t > 2.2 then "+20%" else nil
	end
end }

-- When each photo was taken, and where from: { when, from, to, how wide the lens }
type Snap = { t: number, from: Vector3?, to: Vector3?, fov: number? }
local SNAPS: { [string]: Snap } = {
	zoomies = { t = 1.14, from = V(1, 1.5, 11.5), to = V(0.85, 1.3, 0) },
	tug = { t = 1.2, from = V(0, 2, 15), to = V(0, 1.9, 0) },
	goodboy = { t = 3.6, from = V(0.2, 1.4, 13), to = V(0.35, 1.35, 0) },
	shove = { t = 1.98, from = V(0, 2.8, 18), to = V(0, 2.6, 0) },
	sneeze = { t = 5.9, from = V(0.5, 1.4, 9.2), to = V(0, 1.15, 1.4) },
	shelf = { t = 2, from = V(0.4, 1.8, 11.8), to = V(0.05, 1.35, 0) },
	trout = { t = 2.36, from = V(0.8, 2.6, 18), to = V(0.7, 2.7, 0) },
	dance = { t = 0.95, from = V(0, 1.9, 10.4), to = V(0.1, 1.5, 0) },
	bunnies = { t = 4, from = V(0, 2, 18.5), to = V(0, 1.75, 0) },
	asleep = { t = 1.9, from = V(0.3, 2.3, 11.6), to = V(0, 1.8, 0) },
	bin = { t = 2.1, from = V(0.3, 2.6, 13.4), to = V(0, 2.35, 0) },
	ducks = { t = 4.25, from = V(0, 1.4, 14.6), to = V(-0.1, 1.2, 0) },
	egg = { t = 2.55, from = V(-1.3, 1.9, 14.5), to = V(-1.4, 2, 0) },
	fuse = { t = 0.6, from = V(0, 2.4, 15.5), to = V(0, 1.4, 0) },
	bowling = { t = 1.95, from = V(1.2, 1.8, 15), to = V(1.4, 1.9, 0) },
	chase = { t = 2, from = V(0.4, 4.2, 17), to = V(0.4, 1.9, 0) },
	lamp = { t = 0.85, from = V(0.3, 2.6, 12.5), to = V(0, 2.7, 0) },
	friends = { t = 1.9, from = V(0, 1.8, 15), to = V(0, 2, 0) },
}

-- Showing one -------------------------------------------------------------------------------------------
-- `still`: the photo. `step`: the film, from wherever it's got to; true once it's been all the way through.
-- `grow`: a little more of everybody's fur (it's a lot to do in one go); true when that's all of it.
export type Playing = { still: () -> (), step: (now: number, dt: number) -> boolean, grow: () -> boolean, stop: () -> (), long: number }

-- How many hairs, and blades of grass, there are in one: { on a computer, on a phone or tablet }
local HAIRS, BLADES = { 260, 150 }, { 80, 44 }

-- Somewhere to take one: the light, what's out of focus behind it, and the ground. `high`: how tall it is, in
-- pixels.
function Clips.stage(holder: Frame, place: Place, ground: Color3?, high: number, wide: number, touch: boolean, seed: number): Set.Scene
	Look.shade(holder, place.high, place.low)
	for _, b in place.blurs do
		Skin.blur(holder, "Blur", high, UDim.new(b[1], 0), b[2], b[3], b[4], b[5], touch)
	end
	local set = Set.scene(holder, "Film", 28, wide)
	set.frame.Ambient, set.frame.LightColor, set.frame.LightDirection = place.shade, place.sun, place.from
	if ground then
		-- (Paler the farther off it is, so there's no edge to it. And it's a round hill of it, a soft one.)
		local haze = place.low:Lerp(ground, 0.35)
		for k = 0, 6 do
			Kit.cylinder(set.world, "Ground", 27 - k * 2.7, 1, CF(0, -0.5 + k * 0.005, -2 + k * 1.35), haze:Lerp(ground, math.min(1, k / 5)), SOFT)
		end
		if ground == GRASS or ground == LAWN then
			local random = Random.new(seed * 31)
			for _ = 1, BLADES[if touch then 2 else 1] do
				local x, z = random:NextNumber(-6.5, 6.5), random:NextNumber(-3.5, 5.5)
				local tall = random:NextNumber(0.3, 0.62)
				Kit.egg(set.world, "Blade", V(0.07, tall, 0.05), CF(x, tall * 0.4, z) * A(random:NextNumber(-0.35, 0.35), random:NextNumber(0, 3), random:NextNumber(-0.35, 0.35)), Palette.shade(ground, random:NextNumber(-0.16, 0.16)), SOFT)
			end
		end
	end
	return set
end
Clips.DUSK, Clips.GRASS = DUSK, GRASS
Clips.lens = function(holder: Frame)
	-- Darker toward its corners, the way a lens is.
	Skin.wash(holder, "Lens", Skin.BLACK, 90, { { 0, 0.8 }, { 0.25, 1 }, { 0.7, 1 }, { 1, 0.62 } }, 2)
	Skin.wash(holder, "Lens", Skin.BLACK, 0, { { 0, 0.8 }, { 0.22, 1 }, { 0.78, 1 }, { 1, 0.8 } }, 2)
end

function Clips.play(kind: string, parent: GuiObject, wide: number, star: Star, small: boolean, touch: boolean?): Playing
	local film, snap = FILMS[kind] or FILMS.dance, SNAPS[kind] or SNAPS.dance
	local holder = Look.box(parent, "Clip", UDim2.fromScale(1, 1), nil, Look.WHITE)
	holder.ClipsDescendants = true
	local set = Clips.stage(holder, film.sky, film.ground, parent.Size.Y.Offset, wide, touch == true, #kind)
	local from, to = V(0, 2.9, 13.2), V(0, 1.85, 0)
	local world = set.world
	-- (Every pet that's in it has its fur grown before it takes its place.)
	local cast: { Set.Puppet } = {}
	Set.met = function(p)
		table.insert(cast, p)
	end
	local act = film.make(world, star, function(a, b)
		from, to = a, b
	end)
	Set.met = nil
	local coats: { { Fur.Hair } } = {}
	local growing: { thread } = {}
	for _, p in cast do
		Set.pose(p, CF(), 0, 0)
		local coat: { Fur.Hair } = {}
		table.insert(coats, coat)
		local thread = coroutine.create(function()
			Fur.grow(p.view.model, p, Fur.coat(p), p.id, math.floor(HAIRS[if touch then 2 else 1] / #cast), p.size, coroutine.yield, coat)
		end)
		-- (As far as finding out what there is to grow it on, while it's stood still.)
		coroutine.resume(thread)
		table.insert(growing, thread)
	end
	Clips.lens(holder)

	local plate = Look.box(holder, "Plate", UDim2.fromOffset(10, 10), UDim2.new(0.5, 0, 1, -14), Skin.BLACK, 0.35)
	plate.AnchorPoint = Vector2.new(0.5, 1)
	plate.ZIndex = 3
	Look.round(plate, 8)
	local t = Skin.text(plate, "Words", if small then 17 else 20, "ExtraBold")
	t.Size = UDim2.fromScale(1, 1)
	local time, told = 0, ""
	local function draw(now: number): string?
		local words = act(time, now)
		for _, hairs in coats do
			Fur.lay(hairs)
		end
		return words
	end
	local playing: Playing = { long = film.long, still = function()
		time = snap.t
		draw(snap.t)
		plate.Visible = false
		set.camera.FieldOfView = snap.fov or 24
		set.camera.CFrame = CFrame.lookAt(snap.from or from, snap.to or to)
		time = 0
	end, step = function(now, dt)
		if time == 0 then
			set.camera.FieldOfView = 28
			set.camera.CFrame = CFrame.lookAt(from, to)
		end
		time += dt
		local over = time >= film.long
		time = math.min(time, film.long)
		local words = draw(now)
		plate.Visible = words ~= nil
		if words and told ~= words then
			told = words
			t.Text = words
			plate.Size = UDim2.fromOffset(math.ceil(Look.wide(words, t.TextSize, false)) + 26, if small then 30 else 36)
		end
		return over
	end, grow = function()
		local thread = growing[1]
		if not thread then
			return true
		end
		local coat = coats[#coats - #growing + 1]
		local had = #coat
		local ok, why = coroutine.resume(thread)
		if not ok then
			warn(why)
		end
		Fur.lay(coat, had + 1)
		if coroutine.status(thread) == "dead" then
			table.remove(growing, 1)
		end
		return #growing == 0
	end, stop = function()
		table.clear(growing)
		holder:Destroy()
	end }
	playing.still()
	return playing
end
Clips.films = FILMS
Clips.snaps = SNAPS

return Clips
