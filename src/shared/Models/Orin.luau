--!strict
-- Orin, who helps: a moth boy a little taller than a player, with a great deal of hair, two lit
-- feelers, a long violet coat and a butterfly's wings. He faces -Z and never quite touches the
-- ground, which is where his root is. His moving parts are handed back by joint, for a screen to
-- move (client/Views/OrinView), and his faces by feature, to be shown a few at a time.

local Kit = require(script.Parent.Parent.Kit)
local Again = require(script.Parent.Again)
local Wings = require(script.Parent.Wings)

local Orin = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local NEON = Enum.Material.Neon

export type Joint = { base: CFrame, parts: { BasePart } }
export type Built = {
	model: Model,
	root: Part,
	joints: { [string]: Joint },
	face: { [string]: { BasePart } }, -- by feature: eyes, brows, mouths
	badge: BasePart, -- the lit butterfly on his chest
}

local C = {
	skin = rgb(255, 222, 190),
	hair = rgb(218, 200, 255),
	deep = rgb(188, 160, 246), -- his hair, underneath
	streak = rgb(52, 32, 98),
	brow = rgb(112, 80, 190),
	coat = rgb(116, 74, 166),
	dark = rgb(44, 30, 74),
	trim = rgb(206, 190, 255),
	violet = rgb(150, 104, 234),
	pale = rgb(226, 216, 252),
	glow = rgb(208, 180, 255),
	eye = rgb(150, 98, 236),
	line = rgb(44, 26, 72),
	mouth = rgb(112, 40, 78),
	tongue = rgb(244, 138, 152),
	white = rgb(255, 255, 255),
}
Orin.GLOW = C.glow
local WINGS: Wings.Colours = { edge = rgb(46, 28, 84), near = rgb(142, 204, 255), far = rgb(204, 160, 255), spot = rgb(232, 220, 255), eye = rgb(232, 220, 255) }
local SPAN = 2.9

local FLAT: Kit.Look = { shadow = false }
local LIT: Kit.Look = { material = NEON, shadow = false }

Orin.NECK = V(0, 4.12, 0.05)
Orin.CHEST = V(0, 3.3, -0.4)

-- Which features make up each face.
local MOODS: { [string]: { string } } = {
	Happy = { "ShutL", "ShutR", "Grin" },
	Calm = { "EyeL", "EyeR", "Smile" },
	Curious = { "EyeL", "EyeR", "HighR", "Smile" },
	Wink = { "ShutL", "EyeR", "Grin" },
	Worried = { "EyeL", "EyeR", "SadL", "SadR", "Frown" },
}
Orin.MOODS = MOODS

-- Puts a face on him. `shut`: mid-blink. `say`: his mouth is on the other half of a word.
function Orin.mood(built: Built, name: string, shut: boolean?, say: boolean?)
	local show: { [string]: boolean } = {}
	for _, feature in MOODS[name] or MOODS.Happy do
		if shut and (feature == "EyeL" or feature == "EyeR") then
			feature = if feature == "EyeL" then "ShutL" else "ShutR"
		elseif say then
			feature = if feature == "Grin" then "Smile" elseif feature == "Smile" then "Grin" elseif feature == "Frown" then "Oh" else feature
		end
		show[feature] = true
	end
	for feature, parts in built.face do
		local fade = if show[feature] then 0 else 1
		for _, p in parts do
			p.Transparency = fade
		end
	end
end

local function make(): Built
	local m = Kit.model(nil, "Orin")
	local root = Kit.block(m, "Root", V(1, 1, 1), CF(), C.glow, { fade = 1, shadow = false })
	m.PrimaryPart = root
	local joints: { [string]: Joint } = {}
	local face: { [string]: { BasePart } } = {}
	local now: Joint

	local function joint(name: string, base: CFrame)
		now = { base = base, parts = {} }
		joints[name] = now
	end
	local function add<T>(p: T & BasePart): T
		table.insert(now.parts, p)
		return p
	end
	local function block(name: string, at: CFrame, size: Vector3, colour: Color3, look: Kit.Look?)
		return add(Kit.block(m, name, size, at, colour, look))
	end
	local function egg(name: string, at: CFrame, size: Vector3, colour: Color3, look: Kit.Look?)
		return add(Kit.egg(m, name, size, at, colour, look or FLAT))
	end

	-- Shirt, belt, the long coat open over them, and the butterfly.
	joint("Body", CF(0, 2.4, 0))
	block("Shirt", CF(0, 3.1, 0.03), V(1.4, 1.75, 0.9), C.dark)
	block("Belt", CF(0, 2.45, 0), V(1.1, 0.2, 0.96), C.violet, FLAT)
	block("Buckle", CF(0, 2.45, -0.49), V(0.28, 0.28, 0.06), C.pale, FLAT)
	for _, x in { -1, 1 } do
		block("Coat", CF(x * 0.65, 3.04, 0), V(0.5, 1.9, 1.04), C.coat)
		block("Trim", CF(x * 0.41, 3.0, -0.53), V(0.09, 1.86, 0.06), C.trim, FLAT)
	end
	local badge = egg("Badge", CF(0.15, 3.42, -0.45) * A(0, 0, 0.6), V(0.34, 0.2, 0.08), C.glow, LIT)
	egg("Badge", CF(-0.15, 3.42, -0.45) * A(0, 0, -0.6), V(0.34, 0.2, 0.08), C.glow, LIT)
	egg("Badge", CF(0.1, 3.24, -0.45) * A(0, 0, -0.7), V(0.22, 0.14, 0.08), C.glow, LIT)
	egg("Badge", CF(-0.1, 3.24, -0.45) * A(0, 0, 0.7), V(0.22, 0.14, 0.08), C.glow, LIT)
	-- (A collar he could hide in, lower at the front so his chin shows.)
	block("Collar", CF(0, 4.12, 0.7) * A(0.16, 0, 0), V(1.5, 0.72, 0.18), C.dark)
	for _, x in { -1, 1 } do
		block("Collar", CF(x * 0.84, 4.06, 0.05) * A(-0.1, 0, x * -0.16), V(0.18, 0.62, 1.36), C.dark)
		block("Collar", CF(x * 0.42, 3.93, -0.66) * A(0.14, x * -0.2, x * 0.2), V(0.96, 0.44, 0.2), C.dark)
		block("Trim", CF(x * 0.43, 4.15, -0.7) * A(0.14, x * -0.2, x * 0.2), V(0.98, 0.07, 0.24), C.trim, FLAT)
	end

	-- Arms: a dark sleeve, a wide pale one, a cuff, and a mitten.
	for _, x in { -1, 1 } do
		joint(if x < 0 then "LeftArm" else "RightArm", CF(x * 1.1, 3.72, 0))
		block("Sleeve", CF(x * 1.24, 3.5, 0), V(0.68, 0.8, 0.8), C.coat)
		block("Sleeve", CF(x * 1.24, 2.95, 0), V(0.8, 0.44, 0.92), C.pale)
		block("Cuff", CF(x * 1.24, 2.67, 0), V(0.74, 0.2, 0.86), C.dark, FLAT)
		block("Hand", CF(x * 1.24, 2.33, 0), V(0.58, 0.52, 0.62), C.skin)
		block("Thumb", CF(x * 0.94, 2.45, -0.14) * A(0, 0, x * 0.3), V(0.18, 0.36, 0.24), C.skin, FLAT)
	end

	-- Legs: dark, with a violet arrow at each shin, and pale shoes.
	for _, x in { -1, 1 } do
		joint(if x < 0 then "LeftLeg" else "RightLeg", CF(x * 0.44, 2.3, 0))
		block("Leg", CF(x * 0.44, 1.62, 0), V(0.82, 1.5, 0.88), C.dark)
		block("Shoe", CF(x * 0.44, 0.7, -0.1), V(0.9, 0.4, 1.14), C.pale)
		for _, y in { -1, 1 } do
			block("Arrow", CF(x * 0.44 + y * 0.19, 1.24, -0.45) * A(0, 0, y * -0.6), V(0.48, 0.13, 0.05), C.violet, FLAT)
		end
	end

	-- The coat's tails: two long points, swinging out behind.
	joint("Tails", CF(0, 2.35, 0.45))
	for _, x in { -1, 1 } do
		local at = CF(x * 0.12, 2.42, 0.5) * A(-0.14, 0, x * 0.24)
		add(Kit.wedge(m, "Tail", V(0.12, 1.7, 0.95), at * CFrame.fromMatrix(V(x * 0.475, -0.85, 0), V(0, 0, x), V(0, -1, 0), V(x, 0, 0)), C.coat))
		block("Trim", at * CF(x * 0.475, -0.85, 0) * A(0, 0, x * math.atan2(0.95, 1.7)), V(0.09, 1.92, 0.16), C.trim, FLAT)
	end

	-- Head.
	joint("Head", CFrame.new(Orin.NECK))
	block("Face", CF(0, 4.62, 0), V(1.52, 1.04, 1.34), C.skin)

	-- His faces: flat shapes laid on the front of it, one over another. (A disc with a disc of skin
	-- over most of it leaves a curved line.)
	local feature: { BasePart }
	local function make(name: string)
		feature = {}
		face[name] = feature
	end
	local function on(x: number, y: number, layer: number): CFrame
		return CF(x, y, -0.67 - layer * 0.012)
	end
	local function disc(x: number, y: number, layer: number, across: number, colour: Color3)
		table.insert(feature, add(Kit.cylinder(m, "Mark", across, 0.03, on(x, y, layer) * A(math.rad(90), 0, 0), colour, FLAT)))
	end
	local function line(x: number, y: number, layer: number, wide: number, high: number, turn: number, colour: Color3)
		table.insert(feature, block("Mark", on(x, y, layer) * A(0, 0, turn), V(wide, high, 0.03), colour, FLAT))
	end
	for _, x in { -1, 1 } do
		local side = if x < 0 then "L" else "R"
		make("Eye" .. side)
		disc(x * 0.35, 4.66, 2, 0.44, C.line)
		disc(x * 0.34, 4.62, 3, 0.4, C.eye)
		disc(x * 0.34, 4.65, 4, 0.22, C.line)
		disc(x * 0.34 + 0.08, 4.72, 5, 0.13, C.white)
		make("Shut" .. side)
		disc(x * 0.33, 4.6, 3, 0.36, C.line)
		disc(x * 0.33, 4.52, 4, 0.38, C.skin)
		make("Sad" .. side)
		line(x * 0.34, 4.97, 3, 0.34, 0.07, x * -0.42, C.brow)
	end
	make("HighR")
	line(0.37, 4.98, 4, 0.34, 0.07, 0.16, C.brow)
	make("Grin")
	disc(0, 4.42, 1, 0.42, C.mouth)
	disc(0, 4.32, 2, 0.2, C.tongue)
	line(0, 4.53, 2, 0.48, 0.22, 0, C.skin)
	make("Smile")
	disc(0, 4.52, 1, 0.42, C.line)
	disc(0, 4.6, 2, 0.5, C.skin)
	make("Frown")
	disc(0, 4.22, 1, 0.34, C.line)
	disc(0, 4.17, 2, 0.37, C.skin)
	make("Oh")
	disc(0, 4.33, 1, 0.17, C.mouth)

	-- His hair: a big soft mop, with fat locks laid over it, all falling away from the parting and
	-- turning out at the ends. Each is flat to his head, and thinner towards both ends.
	local crown = V(0, 4.9, 0.1)
	local function lock(a: Vector3, b: Vector3, wide: number, thick: number, colour: Color3)
		local along = (b - a).Unit
		local right = along:Cross((a + b) / 2 - crown).Unit
		egg("Hair", CFrame.fromMatrix((a + b) / 2, right, along, right:Cross(along)), V(wide, (b - a).Magnitude * 1.12, thick), colour)
	end
	local hair, deep = C.hair, C.deep
	egg("Hair", CF(0, 5.36, 0.12), V(2.12, 1.34, 1.94), hair, {})
	egg("Hair", CF(0, 4.85, 0.52), V(2.1, 1.75, 1.26), deep)
	for _, x in { -1, 1 } do
		egg("Hair", CF(x * 0.92, 4.98, 0.12), V(0.66, 1.5, 1.3), deep)
		-- (Over his brow: a short one, and a long one that turns out at the end.)
		lock(V(x * 0.14, 5.86, -0.44), V(x * 0.56, 5.18, -0.88), 0.62, 0.42, if x < 0 then hair else deep)
		lock(V(x * 0.34, 5.82, -0.34), V(x * 0.92, 4.86, -0.78), 0.68, 0.46, hair)
		lock(V(x * 0.8, 5.06, -0.74), V(x * 1.16, 4.56, -0.8), 0.4, 0.3, hair)
		-- (Before his ears; out over them; over the top; low at the side; and down the back.)
		lock(V(x * 0.84, 5.4, -0.32), V(x * 1.02, 4.4, -0.5), 0.58, 0.46, deep)
		lock(V(x * 0.76, 5.44, -0.04), V(x * 1.46, 4.8, -0.08), 0.8, 0.62, hair)
		lock(V(x * 0.36, 5.72, 0.05), V(x * 1.34, 5.7, 0), 0.84, 0.66, hair)
		lock(V(x * 0.84, 4.9, 0.4), V(x * 1.32, 4.28, 0.42), 0.68, 0.58, deep)
		lock(V(x * 0.34, 5.5, 0.88), V(x * 0.7, 4.12, 1.1), 0.94, 0.56, hair)
	end
	lock(V(0.05, 5.86, -0.46), V(-0.02, 4.94, -0.9), 0.48, 0.36, hair)
	lock(V(0.08, 5.74, 0.1), V(0.56, 6.2, 0.06), 0.62, 0.62, hair)
	lock(V(-0.04, 5.74, 0.14), V(-0.38, 6.28, 0.12), 0.64, 0.64, hair)
	lock(V(0, 5.5, 0.95), V(0, 3.98, 1.2), 0.8, 0.54, deep)
	-- (Dark ones underneath, showing between the others.)
	lock(V(0.1, 5.94, -0.46), V(0.25, 5.2, -0.95), 0.28, 0.4, C.streak)
	lock(V(-0.2, 5.94, -0.42), V(-0.75, 5.0, -0.92), 0.3, 0.42, C.streak)
	lock(V(0.12, 5.7, 0.98), V(0.36, 4.12, 1.32), 0.3, 0.46, C.streak)

	-- Feelers: up from the parting, over, and curling down, with a light at the end of each.
	joint("Feelers", CF(0, 5.65, -0.25))
	for _, x in { -1, 1 } do
		local path = { V(x * 0.16, 5.6, -0.28), V(x * 0.26, 6.3, -0.4), V(x * 0.62, 6.78, -0.52), V(x * 1.12, 6.8, -0.62), V(x * 1.42, 6.45, -0.68) }
		for k = 1, 4 do
			local a, b = path[k], path[k + 1]
			egg("Feeler", CFrame.lookAt((a + b) / 2, b, V(0, 0, 1)), V(0.13, 0.13, (b - a).Magnitude * 1.22), C.glow, LIT)
		end
		egg("Lamp", CFrame.new(path[5]), V(0.3, 0.32, 0.3), C.pale, LIT)
	end

	-- Wings: two each side, so they can beat one after the other. (Held a little lower than they're
	-- drawn, to leave his face clear, and with only as much on them as he needs.)
	for _, x in { -1, 1 } do
		local side = if x < 0 then "Left" else "Right"
		local at = CF(x * 0.22, 3.4, 0.62)
		local up, low = Wings.side(m, at, x, SPAN, WINGS, 2)
		for n, half in { up, low } do
			joint(side .. (if n == 1 then "Wing" else "Tail"), at)
			local turn = at * A(0, 0, x * (if n == 1 then -0.3 else 0.1)) * at:Inverse()
			local count: { [string]: number } = {}
			local inner: BasePart? = nil
			for _, p in half.parts do
				local k = (count[p.Name] or 0) + 1
				count[p.Name] = k
				local keep = false
				if p.Name == "Vein" then
					keep = k <= 8
				elseif p.Name == "Cell" and k <= 8 then
					-- (Drawn in two, here all one piece.)
					if k % 2 == 1 then
						inner = p
					elseif inner then
						local from, to = inner.CFrame.Position, p.CFrame.Position
						local way = (to - from).Unit
						from, to = from - way * inner.Size.X / 2, to + way * p.Size.X / 2
						p.Size = V((to - from).Magnitude, p.Size.Y, p.Size.Z)
						p.CFrame = CFrame.new((from + to) / 2) * p.CFrame.Rotation
						p.Color = if n == 1 then WINGS.far:Lerp(WINGS.near, (k - 2) / 6) else WINGS.near:Lerp(WINGS.far, (k - 2) / 6)
						keep = true
					end
				end
				if keep then
					p.CFrame = turn * p.CFrame
					add(p)
				end
			end
			for _, p in half.parts do
				if not table.find(now.parts, p) then
					p:Destroy()
				end
			end
		end
	end

	local built: Built = { model = m, root = root, joints = joints, face = face, badge = badge }
	Orin.mood(built, "Happy")
	return built
end
function Orin.build(parent: Instance?): Built
	local built = Again.make("orin", make)
	if parent then
		built.model.Parent = parent
	end
	return built
end

-- Head and shoulders only, for a picture of him in a corner of the screen.
local BUST: { [string]: { [string]: boolean } } = {
	Body = { Shirt = true, Coat = true, Trim = true, Badge = true, Collar = true },
	LeftArm = { Sleeve = true },
	RightArm = { Sleeve = true },
	Head = { Face = true, Mark = true, Hair = true },
	Feelers = { Feeler = true, Lamp = true },
	LeftWing = { Vein = true, Cell = true },
	RightWing = { Vein = true, Cell = true },
}
function Orin.bust(parent: Instance?): Built
	local built = Orin.build(nil)
	for name, j in built.joints do
		local keep = BUST[name] or {}
		for k = #j.parts, 1, -1 do
			local p = j.parts[k]
			if not keep[p.Name] then
				table.remove(j.parts, k)
				p:Destroy()
			end
		end
	end
	if parent then
		built.model.Parent = parent
	end
	return built
end

return Orin
