--!strict
-- The brainrots as figures (Build 82): each one built of parts, in the round, with a face and a
-- character of its own, for wherever one stands in the world (beside its guest: World/
-- BrainrotWalkers). Every one is the house's own design: a body shaped like what it is (a
-- croissant curls, a baguette stands tall, a cheese is a wedge with holes, a frog sits low and wide),
-- big cartoon eyes with a glint in them, a mouth and brows for its mood, little arms and legs where
-- it has none of its own, and what it wears or carries from its accent (a top hat, a crown, a
-- microphone, a tutu, a jetpack, pearls...).
--
-- BrainrotFigure.build(id, height) returns a Model standing on its feet at the origin, facing -Z
-- (Roblox's forward), `height` studs tall, with its root (the part at its feet, "Root", anchored)
-- as PrimaryPart and every other part welded to it: move the root and the figure goes with it.
-- Nothing in it collides, is hit by a ray or touched.

local Roster = require(script.Parent.Roster)

local BrainrotFigure = {}

local rgb = Color3.fromRGB
local WHITE = rgb(250, 250, 250)
local INK = rgb(20, 16, 20)
local GOLD = rgb(242, 190, 70)

export type Spec = {
	body: string, -- the shape it's built as
	colour: Color3?, -- its main colour (default: the curio's own)
	second: Color3?, -- a second colour (spots, a shell, a mane...)
	mood: string?, -- "happy", "angry", "smug", "sleepy", "proud", "shy"
	wear: { string }?, -- what it wears or carries
	feature: { [string]: any }?, -- the shape's own options
	limbs: Color3?, -- (Build 146) its arms' and legs' colour (default: its own, a shade down)
	iris: Color3?, -- (Build 146) its eyes' colour (default: a warm brown)
}

-- Each brainrot: what it's built as, its mood, and what it wears.
BrainrotFigure.Specs = {
	-- (Build 116) The festive seasons' brainrots (shared/Fests).
	festBollicino = { body = "cup", colour = rgb(246, 214, 120), second = rgb(255, 248, 220), mood = "happy", wear = { "tophat", "sparkles" } },
	festCupidello = { body = "critter", colour = rgb(255, 140, 176), second = rgb(255, 220, 230), mood = "smug", wear = { "bowtie" }, feature = { wings = true } },
	festFiocco = { body = "scoops", colour = rgb(200, 230, 255), second = rgb(140, 190, 240), mood = "sleepy", wear = { "scarf", "snow" } },
	festTrifoglio = { body = "critter", colour = rgb(90, 200, 110), second = rgb(40, 120, 60), mood = "proud", wear = { "tophat", "coins" } },
	festConiglietto = { body = "egg", colour = rgb(250, 210, 232), second = rgb(200, 230, 190), mood = "happy", wear = { "flower" } },
	festConchiglio = { body = "macaron", colour = rgb(255, 206, 160), second = rgb(255, 240, 210), mood = "smug", wear = { "visor" } },
	festZuccone = { body = "pumpkin", colour = rgb(255, 150, 50), second = rgb(60, 120, 40), mood = "smug", wear = { "ghost", "candle" } },
	festTacchino = { body = "critter", colour = rgb(170, 110, 60), second = rgb(220, 70, 50), mood = "proud", wear = { "waistcoat" }, feature = { beak = true } },
	festBastoncino = { body = "loaf", colour = rgb(240, 80, 90), second = rgb(255, 255, 255), mood = "happy", wear = { "scarf", "snow" } },
	croissantino = { body = "crescent", mood = "angry", wear = {} },
	baguettone = { body = "loaf", mood = "proud", wear = { "flex" } },
	pigeonetto = { body = "critter", colour = rgb(140, 150, 170), second = rgb(110, 170, 150), mood = "smug", wear = { "tophat" }, feature = { beak = true, wings = true } },
	fromaggio = { body = "wedge", colour = rgb(246, 206, 80), mood = "sleepy", wear = { "ghost" }, feature = { holes = true } },
	teacupo = { body = "cup", colour = rgb(200, 226, 236), second = rgb(120, 70, 40), mood = "happy", wear = { "swirl" } },
	moustachio = { body = "head", colour = rgb(236, 196, 160), second = rgb(70, 46, 34), mood = "proud", wear = { "tophat", "moustache", "monocle" } },
	gelato = { body = "scoops", colour = rgb(250, 190, 210), mood = "happy", wear = { "mic" } },
	chatCouture = { body = "critter", colour = rgb(60, 50, 70), second = rgb(230, 120, 170), mood = "smug", wear = { "dress", "pearls" }, feature = { ears = "cat", tail = "thin", whiskers = true } },
	macaronMaestro = { body = "macaron", colour = rgb(240, 150, 180), mood = "happy", wear = { "baton", "bowtie" } },
	snailExpress = { body = "critter", colour = rgb(170, 200, 120), second = rgb(150, 110, 70), mood = "happy", wear = { "jetpack", "goggles" }, feature = { shell = true, low = true, stalks = true } },
	lobsterLuxe = { body = "critter", colour = rgb(220, 70, 60), mood = "smug", wear = { "pearls" }, feature = { claws = true, stalks = true } },
	pianoPanda = { body = "critter", colour = rgb(240, 240, 240), second = rgb(28, 28, 32), mood = "sleepy", wear = { "keys", "bowtie" }, feature = { ears = "round", patches = true } },
	goldenGoose = { body = "critter", colour = rgb(244, 196, 70), mood = "proud", wear = { "sparkles" }, feature = { beak = true, neck = 0.35, wings = true } },
	frogKing = { body = "critter", colour = rgb(90, 170, 80), second = rgb(220, 240, 180), mood = "proud", wear = { "crown", "cape" }, feature = { low = true, bigEyes = true } },
	moonCheese = { body = "moon", colour = rgb(250, 230, 150), mood = "sleepy", wear = { "nightcap" } },
	bananino = { body = "banana", colour = rgb(250, 220, 90), mood = "happy", wear = { "tutu" } },
	spaghettone = { body = "plate", colour = rgb(240, 200, 120), second = rgb(200, 60, 40), mood = "happy", wear = { "mask" } },
	espressivo = { body = "cup", colour = rgb(250, 248, 244), second = rgb(70, 40, 24), mood = "angry", wear = { "bolt" }, feature = { small = true } },
	giraffa = { body = "critter", colour = rgb(240, 196, 110), second = rgb(170, 110, 50), mood = "happy", wear = { "cone" }, feature = { neck = 0.75, spots = true, ears = "nub" } },
	tartaruga = { body = "critter", colour = rgb(110, 180, 110), second = rgb(70, 110, 60), mood = "proud", wear = { "goggles", "scarf" }, feature = { shell = true, low = true } },
	pizzaVolante = { body = "wedge", colour = rgb(246, 196, 90), second = rgb(200, 60, 40), mood = "happy", wear = { "wings" }, feature = { pizza = true } },
	polpoPostino = { body = "critter", colour = rgb(230, 110, 150), mood = "happy", wear = { "postcap", "letters" }, feature = { tentacles = true } },
	coccodrillo = { body = "critter", colour = rgb(70, 140, 80), second = rgb(230, 230, 210), mood = "smug", wear = { "bowtie", "tray" }, feature = { snout = "long", teeth = true } },
	fenicottero = { body = "critter", colour = rgb(250, 130, 170), mood = "smug", wear = { "briefcase", "tie" }, feature = { beak = true, neck = 0.6, legs = "long" } },
	gattinoGalattico = { body = "critter", colour = rgb(90, 80, 170), second = rgb(200, 220, 255), mood = "sleepy", wear = { "helmet" }, feature = { ears = "cat", tail = "thin" } },
	unicornetto = { body = "critter", colour = rgb(244, 230, 252), second = rgb(220, 150, 250), mood = "happy", wear = { "swirl", "sparkles" }, feature = { horn = true, mane = true, ears = "nub" } },
	dragoDorato = { body = "critter", colour = rgb(230, 170, 40), second = rgb(180, 60, 40), mood = "smug", wear = { "coins" }, feature = { wings = true, horns = true, snout = "short", tail = "spike" } },
	reginaBallo = { body = "queen", colour = rgb(120, 40, 90), second = rgb(240, 214, 190), mood = "proud", wear = { "crown", "pearls" } },
	ladroLussuoso = { body = "critter", colour = rgb(90, 90, 96), second = rgb(30, 30, 34), mood = "smug", wear = { "tophat", "bowtie", "bag" }, feature = { ears = "round", mask = true, tail = "ringed" } },
	gattoGioielliere = { body = "critter", colour = rgb(228, 196, 120), second = rgb(140, 210, 255), mood = "smug", wear = { "monocle", "gem" }, feature = { ears = "cat", tail = "thin", whiskers = true } },
	topoTesoriere = { body = "critter", colour = rgb(130, 110, 100), second = rgb(60, 140, 80), mood = "proud", wear = { "visor", "coins" }, feature = { ears = "round", snout = "short" } },
	dirigenteSupremo = { body = "case", colour = rgb(60, 40, 30), second = rgb(40, 44, 60), mood = "proud", wear = { "tie" } },
	pavoneDoro = { body = "critter", colour = rgb(214, 170, 60), second = rgb(60, 160, 140), mood = "proud", wear = { "sparkles" }, feature = { beak = true, neck = 0.3, fan = true } },
	banchiereBianco = { body = "head", colour = rgb(236, 200, 170), second = rgb(240, 240, 244), mood = "smug", wear = { "tophat", "monocle", "cash" } },
	uovoMezzanotte = { body = "egg", colour = rgb(40, 40, 90), second = GOLD, mood = "sleepy", wear = { "moon", "jewels" } },
	tazzaImperiale = { body = "cup", colour = rgb(200, 220, 230), second = rgb(110, 150, 90), mood = "proud", wear = { "crown" } },
	orologioRe = { body = "watch", colour = rgb(200, 160, 70), mood = "proud", wear = { "crown" } },
	lupoBorsa = { body = "critter", colour = rgb(90, 90, 100), second = rgb(220, 220, 226), mood = "smug", wear = { "waistcoat", "tie" }, feature = { ears = "pointed", snout = "long" } },
	cignoInverno = { body = "critter", colour = rgb(220, 240, 255), second = rgb(150, 210, 255), mood = "shy", wear = { "snow" }, feature = { beak = true, neck = 0.6, wings = true } },
	coniglioPrimavera = { body = "critter", colour = rgb(244, 220, 230), second = rgb(220, 180, 90), mood = "happy", wear = { "waistcoat", "flower" }, feature = { ears = "long" } },
	zuccaArgento = { body = "pumpkin", colour = rgb(200, 200, 212), mood = "smug", wear = { "candle" } },
	-- (Build 105) The Grand Auction's three new limited lots.
	leoneOro = { body = "critter", colour = rgb(236, 180, 60), second = rgb(150, 30, 50), mood = "proud", wear = { "crown", "cape", "sparkles" }, feature = { ears = "round", mane = true, snout = "short", tail = "thin" } },
	corvoDiamante = { body = "critter", colour = rgb(44, 48, 66), second = rgb(150, 232, 255), mood = "smug", wear = { "monocle", "gem", "sparkles" }, feature = { beak = true, wings = true } },
	rennaGhiaccio = { body = "critter", colour = rgb(206, 232, 255), second = rgb(120, 180, 255), mood = "happy", wear = { "snow", "scarf" }, feature = { ears = "pointed", horns = true, snout = "short" } },
	midnightOwl = { body = "critter", colour = rgb(50, 50, 80), second = rgb(220, 200, 120), mood = "sleepy", wear = { "moon" }, feature = { beak = true, bigEyes = true, tufts = true, wings = true } },
} :: { [string]: Spec }

---------------------------------------------------------------------------------------------------
-- The pieces
---------------------------------------------------------------------------------------------------
type Ctx = { model: Model, root: BasePart, s: number, flex: boolean, tone: Color3?, iris: Color3? }

local function weld(c: Ctx, p: BasePart)
	p.Anchored = false
	p.Massless = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	local w = Instance.new("WeldConstraint")
	w.Part0 = c.root
	w.Part1 = p
	w.Parent = p
	p.Parent = c.model
end

-- A part of the figure: `size` and `at` in the figure's units (its height is 1).
local function piece(c: Ctx, name: string, shape: string, size: Vector3, at: CFrame, colour: Color3, material: Enum.Material?): BasePart
	local s = c.s
	local p: BasePart
	if shape == "wedge" then
		p = Instance.new("WedgePart")
	else
		local part = Instance.new("Part")
		if shape == "cylinder" then
			part.Shape = Enum.PartType.Cylinder
		elseif shape == "ball" then
			part.Shape = Enum.PartType.Ball
		end
		p = part
	end
	p.Name = name
	p.Size = Vector3.new(math.max(0.05, size.X * s), math.max(0.05, size.Y * s), math.max(0.05, size.Z * s))
	p.CFrame = c.root.CFrame * CFrame.new(at.Position * s) * at.Rotation
	p.Color = colour
	p.Material = material or Enum.Material.SmoothPlastic
	-- (Build 109) Finished like a collectible: the body in a soft vinyl sheen; jewels cut glass that
	-- catch the light rather than glow flat; the house's gold real metal. (Eyes, flames and the
	-- like keep their own light.)
	if p.Material == Enum.Material.SmoothPlastic then
		p.Reflectance = 0.06
		if colour == GOLD then
			p.Material = Enum.Material.Metal
			p.Reflectance = 0.22
		end
	elseif p.Material == Enum.Material.Neon and name == "Jewel" then
		p.Material = Enum.Material.Glass
		p.Reflectance = 0.35
		p.Transparency = 0.1
	end
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape == "egg" then
		-- (An ellipsoid: a block worn as a sphere of its own size.)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
	end
	weld(c, p)
	return p
end

local function V(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end
local function at(x: number, y: number, z: number): CFrame
	return CFrame.new(x, y, z)
end
-- A cylinder standing up (Roblox's cylinders lie along X).
local function upright(x: number, y: number, z: number): CFrame
	return CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.rad(90))
end

local function shade(c: Color3, by: number): Color3
	return c:Lerp(rgb(0, 0, 0), by)
end
local function light(c: Color3, by: number): Color3
	return c:Lerp(rgb(255, 255, 255), by)
end

-- (Build 146) Shared by the faces and the real brainrots below.
local SKIN = rgb(236, 194, 160)

-- A rod from `a` to `b` (figure units), `thick` across.
local function rod(c: Ctx, name: string, a: Vector3, b: Vector3, thick: number, colour: Color3, material: Enum.Material?): BasePart
	local d = b - a
	local len = math.max(d.Magnitude, 0.01)
	local dir = d / len
	local up = if math.abs(dir.Y) < 0.95 then V(0, 1, 0) else V(1, 0, 0)
	local y = (up - dir * dir:Dot(up)).Unit
	return piece(c, name, "cylinder", V(len, thick, thick), CFrame.fromMatrix((a + b) / 2, dir, y, dir:Cross(y)), colour, material)
end

-- A flat blade from `a` to `b`, `w` wide.
local function blade(c: Ctx, name: string, a: Vector3, b: Vector3, w: number, colour: Color3, material: Enum.Material?): BasePart
	local d = b - a
	local len = math.max(d.Magnitude, 0.01)
	local dir = d / len
	local side = if math.abs(dir.Z) < 0.95 then V(0, 0, 1) else V(1, 0, 0)
	local x = (side - dir * dir:Dot(side)).Unit
	return piece(c, name, "block", V(w, len, w * 0.3), CFrame.fromMatrix((a + b) / 2, dir:Cross(x), dir, x), colour, material)
end

-- A limb through `pts`, with a joint at each bend so it reads as one piece.
local function bent(c: Ctx, name: string, pts: { Vector3 }, thick: number, colour: Color3, material: Enum.Material?)
	for i = 1, #pts - 1 do
		rod(c, name, pts[i], pts[i + 1], thick, colour, material)
	end
	for i = 2, #pts - 1 do
		piece(c, name, "ball", V(thick, thick, thick), CFrame.new(pts[i]), colour, material)
	end
end

-- A rotation that faces `look` (its -Z along it).
local function facing(look: Vector3): CFrame
	local back = -look.Unit
	local right = V(0, 1, 0):Cross(back)
	right = if right.Magnitude < 1e-4 then V(1, 0, 0) else right.Unit
	return CFrame.fromMatrix(V(0, 0, 0), right, back:Cross(right), back)
end

-- An eye at `p` looking along `look`, `size` across: a white with an iris of `iris` and its pupil
-- (a slit for a cat or a crocodile), a glint; `lid` (the skin's colour) half-shuts it, calm.
-- No `iris`: a bead, black and glossy (a shark's, a goose's).
local function eyeAt(c: Ctx, p: Vector3, look: Vector3, size: number, iris: Color3?, slit: boolean?, lid: Color3?)
	local R = facing(look)
	local f = look.Unit
	if not iris then
		piece(c, "Eye", "ball", V(size, size, size), CFrame.new(p), rgb(14, 14, 18))
		piece(c, "Glint", "ball", V(size * 0.3, size * 0.3, size * 0.3), CFrame.new(p + f * size * 0.38) * R * CFrame.new(size * 0.12, size * 0.14, 0), WHITE, Enum.Material.Neon)
		return
	end
	piece(c, "Eye", "ball", V(size, size, size), CFrame.new(p), WHITE)
	piece(c, "Iris", "egg", V(size * 0.66, size * 0.66, size * 0.3), CFrame.new(p + f * size * 0.37) * R, iris)
	if slit then
		piece(c, "Pupil", "egg", V(size * 0.14, size * 0.56, size * 0.12), CFrame.new(p + f * size * 0.46) * R, INK)
	else
		piece(c, "Pupil", "egg", V(size * 0.34, size * 0.34, size * 0.14), CFrame.new(p + f * size * 0.46) * R, INK)
	end
	piece(c, "Glint", "ball", V(size * 0.16, size * 0.16, size * 0.16), CFrame.new(p + f * size * 0.5) * R * CFrame.new(size * 0.12, size * 0.14, 0), WHITE, Enum.Material.Neon)
	if lid then
		piece(c, "Lid", "egg", V(size * 1.08, size * 0.6, size * 1.08), CFrame.new(p) * R * CFrame.new(0, size * 0.26, 0), lid)
	end
end

-- A brow over an eye at `p`: tilted down at the middle when cross (`tilt` > 0 on the right eye).
local function browAt(c: Ctx, p: Vector3, look: Vector3, size: number, tilt: number, colour: Color3)
	piece(c, "Brow", "block", V(size * 0.95, size * 0.18, size * 0.2), CFrame.new(p) * facing(look) * CFrame.new(0, size * 0.66, -size * 0.2) * CFrame.Angles(0, 0, math.rad(tilt)), colour)
end

-- The face: two big eyes with a glint, brows for its mood, a mouth. `centre`: the middle of the
-- face, on its front surface; `r`: how big the face is.
local function face(c: Ctx, centre: Vector3, r: number, mood: string, big: boolean?, beak: boolean?, skin: Color3?)
	-- (Build 146) Eyes made as eyes, not googly discs: a white, a warm iris, a pupil and a glint,
	-- set into the face; half-shut by a lid of its own colour when sleepy, glancing when smug.
	local size = r * (if big then 0.6 else 0.46)
	local gap = r * 0.42
	for _, side in { -1, 1 } do
		local e = centre + V(side * gap, r * 0.12, size * 0.12)
		local look = if mood == "smug" then V(side * 0.25, -0.08, -1) elseif mood == "shy" then V(side * 0.1, -0.2, -1) else V(side * 0.08, 0, -1)
		eyeAt(c, e, look, size, c.iris or rgb(96, 64, 40), false, if mood == "sleepy" then (skin or shade(WHITE, 0.2)) else nil)
		-- Brows: down at the middle when angry, up when proud or shy.
		local tilt = if mood == "angry" then -side * 24 elseif mood == "proud" or mood == "shy" then side * 12 elseif mood == "smug" then side * 6 else 0
		browAt(c, e, V(0, 0, -1), size, tilt, if skin then shade(skin, 0.55) else INK)
	end
	-- The mouth: a grin, a grimace, a smirk, an o. (A bird's beak is its mouth.)
	local m = centre + V(0, -r * 0.34, -0.01)
	if beak then
		local _ = m
	elseif mood == "angry" then
		piece(c, "Mouth", "block", V(r * 0.42, r * 0.07, r * 0.06), at(m.X, m.Y, m.Z) * CFrame.Angles(0, 0, math.rad(-4)), INK)
	elseif mood == "smug" then
		piece(c, "Mouth", "block", V(r * 0.34, r * 0.06, r * 0.06), at(m.X + r * 0.08, m.Y + r * 0.03, m.Z) * CFrame.Angles(0, 0, math.rad(14)), INK)
	elseif mood == "sleepy" or mood == "shy" then
		piece(c, "Mouth", "egg", V(r * 0.16, r * 0.12, r * 0.06), at(m.X, m.Y, m.Z), INK)
	else
		piece(c, "Mouth", "egg", V(r * 0.46, r * 0.24, r * 0.08), at(m.X, m.Y, m.Z), INK)
		piece(c, "Tongue", "egg", V(r * 0.24, r * 0.1, r * 0.08), at(m.X, m.Y - r * 0.06, m.Z - 0.004), rgb(230, 90, 110))
	end
	-- Cheeks, a little blush.
	if mood == "happy" or mood == "shy" then
		for _, side in { -1, 1 } do
			piece(c, "Blush", "egg", V(r * 0.2, r * 0.1, r * 0.04), at(centre.X + side * r * 0.62, centre.Y - r * 0.2, centre.Z + 0.005), rgb(255, 140, 150), Enum.Material.Neon).Transparency = 0.5
		end
	end
end

-- Little legs with shoes, and arms with hands, for a figure with none of its own.
-- `hip`: where the legs join (their height); `shoulder`: the arms' height; `wide`: how far apart.
-- (Build 146) In the figure's own colour (c.tone), solid and bent at the elbow, not the black
-- sticks and white cartoon gloves every figure used to share.
local function limbs(c: Ctx, hip: number, shoulder: number, wide: number)
	local flex = c.flex
	local tone = c.tone or INK
	for _, side in { -1, 1 } do
		local x = side * wide * 0.45
		rod(c, "Leg", V(x, hip, 0), V(x * 1.05, 0.06, -0.01), 0.07, tone)
		piece(c, "Shoe", "egg", V(0.13, 0.075, 0.19), at(x * 1.05, 0.037, -0.04), shade(tone, 0.45))
		local s0 = V(side * (wide * 0.5 - 0.03), shoulder, 0)
		local elbow = s0 + V(side * 0.1, if flex then 0.02 else -0.08, -0.02)
		local hand = elbow + V(side * 0.06, if flex then 0.12 else 0.04, -0.03)
		bent(c, "Arm", { s0, elbow, hand }, 0.055, tone)
		piece(c, "Hand", "ball", V(0.075, 0.075, 0.075), CFrame.new(hand), light(tone, 0.12))
		if flex then
			piece(c, "Muscle", "egg", V(0.09, 0.07, 0.07), CFrame.new(elbow + V(-side * 0.02, 0.04, 0)), light(tone, 0.08))
		end
	end
end

---------------------------------------------------------------------------------------------------
-- The bodies (each returns its face's middle on its front, the face's size, and the top of it)
---------------------------------------------------------------------------------------------------
type Shape = (c: Ctx, sp: Spec, col: Color3, two: Color3) -> (Vector3, number, number)

local BODIES: { [string]: Shape } = {}

BODIES.crescent = function(c, _sp, col, _two)
	-- A croissant: five segments round a curl, fattest in the middle, darker at the folds.
	for i = -2, 2 do
		local a = math.rad(i * 26)
		local fat = 0.36 - math.abs(i) * 0.07
		local p = V(math.sin(a) * 0.32, 0.42 + math.cos(a) * 0.06 - math.abs(i) * 0.03, math.cos(a) * 0.02)
		piece(c, "Crust", "egg", V(fat * 0.95, fat, fat), at(p.X, p.Y, p.Z) * CFrame.Angles(0, 0, -a), if i % 2 == 0 then col else shade(col, 0.15))
	end
	limbs(c, 0.24, 0.42, 0.5)
	return V(0, 0.46, -0.17), 0.26, 0.62
end

BODIES.loaf = function(c, _sp, col, _two)
	-- A baguette, standing tall, with its scores.
	piece(c, "Loaf", "cylinder", V(0.62, 0.26, 0.26), upright(0, 0.55, 0), col)
	piece(c, "Top", "ball", V(0.26, 0.26, 0.26), at(0, 0.86, 0), col)
	piece(c, "End", "ball", V(0.26, 0.26, 0.26), at(0, 0.24, 0), shade(col, 0.05))
	for i = 0, 2 do
		piece(c, "Score", "block", V(0.16, 0.03, 0.03), at(0, 0.38 + i * 0.13, -0.125) * CFrame.Angles(0, 0, math.rad(30)), light(col, 0.3))
	end
	limbs(c, 0.2, 0.5, 0.3)
	return V(0, 0.74, -0.13), 0.13, 0.98
end

BODIES.wedge = function(c, sp, col, two)
	-- A wedge of cheese with its holes, or a slice of pizza with its toppings.
	-- (Build 146) Turned to show its shape from the front: the cheese's triangle, and the pizza a
	-- real slice, point down, crust on top (each used to show a guest a flat box).
	local pizza = sp.feature and sp.feature.pizza
	if pizza then
		local d, h, cy = 0.22, 0.3, 0.5
		piece(c, "Slice", "wedge", V(0.06, h * 2, d * 2), at(-d, cy, 0) * CFrame.Angles(math.pi, 0, 0) * CFrame.Angles(0, math.pi / 2, 0), col)
		piece(c, "Slice", "wedge", V(0.06, h * 2, d * 2), at(d, cy, 0) * CFrame.Angles(0, 0, math.pi) * CFrame.Angles(0, math.pi / 2, 0), col)
		rod(c, "Crust", V(-d * 2 - 0.03, cy + h, 0.005), V(d * 2 + 0.03, cy + h, 0.005), 0.09, shade(col, 0.3))
		for _, p in { V(-0.15, 0.71, 0), V(0.15, 0.71, 0), V(0, 0.37, 0) } do
			piece(c, "Pepperoni", "cylinder", V(0.015, 0.1, 0.1), at(p.X, p.Y, -0.035) * CFrame.Angles(0, math.rad(90), 0), two)
		end
		limbs(c, 0.36, 0.6, 0.12)
		return V(0, 0.55, -0.035), 0.13, cy + h + 0.04
	end
	piece(c, "Wedge", "wedge", V(0.4, 0.5, 0.6), at(0, 0.45, 0) * CFrame.Angles(0, math.rad(90), 0), col)
	if sp.feature and sp.feature.holes then
		for _, p in { V(0.22, 0.58, -0.2), V(-0.17, 0.27, -0.2), V(0.25, 0.27, -0.2), V(-0.05, 0.5, 0.0) } do
			piece(c, "Hole", "ball", V(0.08, 0.08, 0.08), at(p.X, p.Y, p.Z), shade(col, 0.3))
		end
	end
	limbs(c, 0.2, 0.36, 0.5)
	return V(0.06, 0.36, -0.2), 0.17, 0.7
end

BODIES.banana = function(c, _sp, col, _two)
	for i = 0, 3 do
		local a = math.rad(-20 + i * 14)
		piece(c, "Peel", "egg", V(0.24, 0.28, 0.22), at(math.sin(a) * 0.18, 0.28 + i * 0.17, 0) * CFrame.Angles(0, 0, -a), if i == 3 then shade(col, 0.1) else col)
	end
	piece(c, "Tip", "ball", V(0.07, 0.07, 0.07), at(0.12, 0.85, 0), rgb(90, 60, 30))
	limbs(c, 0.2, 0.45, 0.32)
	return V(0, 0.55, -0.11), 0.13, 0.88
end

BODIES.plate = function(c, _sp, col, two)
	piece(c, "Plate", "cylinder", V(0.06, 0.74, 0.74), upright(0, 0.22, 0), WHITE)
	piece(c, "Noodles", "egg", V(0.6, 0.42, 0.56), at(0, 0.44, 0), col)
	for i = 1, 6 do
		local a = i * 1.05
		piece(c, "Strand", "cylinder", V(0.42, 0.04, 0.04), at(math.cos(a) * 0.12, 0.48 + (i % 3) * 0.06, math.sin(a) * 0.12) * CFrame.Angles(0, a, math.rad(20)), light(col, 0.15))
	end
	piece(c, "Meatball", "ball", V(0.17, 0.17, 0.17), at(0.1, 0.68, 0.04), two)
	limbs(c, 0.2, 0.4, 0.6)
	return V(0, 0.46, -0.26), 0.18, 0.76
end

BODIES.scoops = function(c, _sp, col, _two)
	-- A cone of three scoops: strawberry, vanilla, its own colour on top.
	for i = 0, 3 do
		local w = 0.3 - i * 0.065
		piece(c, "Cone", "cylinder", V(0.09, w, w), upright(0, 0.3 - i * 0.07, 0), rgb(210, 150, 80))
	end
	piece(c, "Scoop", "ball", V(0.32, 0.32, 0.32), at(0, 0.44, 0), rgb(250, 240, 220))
	piece(c, "Scoop", "ball", V(0.3, 0.3, 0.3), at(0, 0.66, 0), rgb(240, 120, 150))
	piece(c, "Scoop", "ball", V(0.28, 0.28, 0.28), at(0, 0.86, 0), col)
	piece(c, "Cherry", "ball", V(0.08, 0.08, 0.08), at(0, 1.0, 0), rgb(220, 30, 40))
	limbs(c, 0.16, 0.44, 0.32)
	return V(0, 0.68, -0.14), 0.14, 1
end

BODIES.macaron = function(c, _sp, col, _two)
	piece(c, "Shell", "egg", V(0.66, 0.24, 0.6), at(0, 0.36, 0), col)
	piece(c, "Cream", "cylinder", V(0.09, 0.6, 0.6), upright(0, 0.52, 0), WHITE)
	piece(c, "Shell", "egg", V(0.66, 0.24, 0.6), at(0, 0.68, 0), col)
	limbs(c, 0.24, 0.5, 0.62)
	return V(0, 0.52, -0.3), 0.2, 0.8
end

BODIES.cup = function(c, sp, col, two)
	local small = sp.feature and sp.feature.small
	local k = if small then 0.8 else 1
	piece(c, "Saucer", "cylinder", V(0.05, 0.72 * k, 0.72 * k), upright(0, 0.22, 0), light(col, 0.3))
	piece(c, "Cup", "cylinder", V(0.42 * k, 0.5 * k, 0.5 * k), upright(0, 0.25 + 0.21 * k, 0), col)
	piece(c, "Brew", "cylinder", V(0.02, 0.44 * k, 0.44 * k), upright(0, 0.25 + 0.42 * k, 0), two)
	piece(c, "Handle", "cylinder", V(0.06, 0.2 * k, 0.2 * k), at(0.29 * k, 0.25 + 0.22 * k, 0) * CFrame.Angles(0, math.rad(90), 0), col)
	piece(c, "Rim", "cylinder", V(0.03, 0.52 * k, 0.52 * k), upright(0, 0.25 + 0.42 * k, 0), GOLD, Enum.Material.Metal)
	limbs(c, 0.2, 0.25 + 0.2 * k, 0.5 * k)
	return V(0, 0.25 + 0.2 * k, -0.25 * k), 0.17 * k, 0.25 + 0.44 * k
end

BODIES.head = function(c, _sp, col, two)
	-- A gentleman who is mostly head: a round face over a suit.
	piece(c, "Suit", "egg", V(0.4, 0.36, 0.32), at(0, 0.3, 0), two)
	piece(c, "Shirt", "egg", V(0.16, 0.26, 0.04), at(0, 0.32, -0.15), WHITE)
	piece(c, "Head", "ball", V(0.5, 0.5, 0.5), at(0, 0.66, 0), col)
	limbs(c, 0.14, 0.36, 0.36)
	return V(0, 0.66, -0.24), 0.2, 0.92
end

BODIES.egg = function(c, _sp, col, two)
	piece(c, "Egg", "egg", V(0.56, 0.78, 0.56), at(0, 0.5, 0), col)
	for i = 0, 2 do
		piece(c, "Band", "cylinder", V(0.03, 0.5 - math.abs(i - 1) * 0.08, 0.5 - math.abs(i - 1) * 0.08), upright(0, 0.34 + i * 0.16, 0), two, Enum.Material.Metal)
	end
	limbs(c, 0.18, 0.46, 0.5)
	return V(0, 0.56, -0.27), 0.19, 0.9
end

BODIES.case = function(c, _sp, col, two)
	piece(c, "Case", "block", V(0.62, 0.46, 0.22), at(0, 0.48, 0), col, Enum.Material.Leather)
	for i = -2, 2 do
		piece(c, "Pinstripe", "block", V(0.008, 0.44, 0.01), at(i * 0.1, 0.48, -0.112), light(two, 0.4))
	end
	piece(c, "Handle", "block", V(0.22, 0.05, 0.05), at(0, 0.76, 0), shade(col, 0.3))
	piece(c, "Clasp", "block", V(0.08, 0.05, 0.02), at(-0.18, 0.66, -0.115), GOLD, Enum.Material.Metal)
	piece(c, "Clasp", "block", V(0.08, 0.05, 0.02), at(0.18, 0.66, -0.115), GOLD, Enum.Material.Metal)
	limbs(c, 0.25, 0.48, 0.62)
	return V(0, 0.48, -0.115), 0.17, 0.78
end

BODIES.watch = function(c, _sp, col, _two)
	piece(c, "Strap", "block", V(0.2, 0.86, 0.06), at(0, 0.48, 0.05), rgb(70, 40, 30), Enum.Material.Leather)
	piece(c, "Case", "cylinder", V(0.1, 0.56, 0.56), at(0, 0.5, 0) * CFrame.Angles(0, math.rad(90), 0), col, Enum.Material.Metal)
	piece(c, "Dial", "cylinder", V(0.02, 0.48, 0.48), at(0, 0.5, -0.055) * CFrame.Angles(0, math.rad(90), 0), rgb(250, 246, 236))
	piece(c, "Hand", "block", V(0.02, 0.18, 0.01), at(0, 0.56, -0.068), INK)
	piece(c, "Hand", "block", V(0.13, 0.02, 0.01), at(0.06, 0.5, -0.068), INK)
	piece(c, "Crown", "cylinder", V(0.06, 0.08, 0.08), at(0.32, 0.5, 0), col, Enum.Material.Metal)
	limbs(c, 0.2, 0.5, 0.56)
	return V(0, 0.44, -0.07), 0.16, 0.8
end

BODIES.pumpkin = function(c, _sp, col, _two)
	for i = -2, 2 do
		piece(c, "Rib", "egg", V(0.26, 0.5, 0.5 - math.abs(i) * 0.04), at(i * 0.12, 0.42, 0), if i % 2 == 0 then col else shade(col, 0.12), Enum.Material.Metal)
	end
	piece(c, "Stem", "cylinder", V(0.14, 0.06, 0.06), upright(0, 0.72, 0), rgb(80, 110, 60))
	limbs(c, 0.18, 0.42, 0.6)
	return V(0, 0.42, -0.25), 0.2, 0.78
end

BODIES.moon = function(c, _sp, col, _two)
	piece(c, "Moon", "ball", V(0.7, 0.7, 0.7), at(0, 0.5, 0), col)
	for _, p in { V(-0.2, 0.7, -0.24), V(0.22, 0.32, -0.22), V(0.24, 0.66, -0.18), V(-0.24, 0.3, -0.2) } do
		piece(c, "Crater", "cylinder", V(0.03, 0.12, 0.12), at(p.X, p.Y, p.Z) * CFrame.Angles(0, math.rad(90), 0), shade(col, 0.18))
	end
	limbs(c, 0.16, 0.48, 0.6)
	return V(0, 0.5, -0.34), 0.22, 0.86
end

BODIES.queen = function(c, _sp, col, two)
	-- A ball gown in tiers, her face above it.
	for i = 0, 3 do
		local w = 0.74 - i * 0.14
		piece(c, "Gown", "cylinder", V(0.14, w, w), upright(0, 0.07 + i * 0.13, 0), if i % 2 == 0 then col else shade(col, 0.15))
	end
	piece(c, "Bodice", "egg", V(0.26, 0.24, 0.2), at(0, 0.6, 0), col)
	piece(c, "Head", "ball", V(0.3, 0.3, 0.3), at(0, 0.82, 0), two)
	piece(c, "Hair", "egg", V(0.32, 0.22, 0.3), at(0, 0.9, 0.03), rgb(60, 30, 20))
	for _, side in { -1, 1 } do
		piece(c, "Arm", "cylinder", V(0.22, 0.04, 0.04), at(side * 0.18, 0.56, 0) * CFrame.Angles(0, 0, math.rad(side * 40)), two)
	end
	return V(0, 0.8, -0.145), 0.1, 0.98
end

-- An animal: a round body and a head, and whatever it has of its own.
BODIES.critter = function(c, sp, col, two)
	local f: { [string]: any } = sp.feature or {}
	local low = f.low == true
	local neck = tonumber(f.neck) or 0
	local legsLong = f.legs == "long"
	local bodyY = if low then 0.24 elseif legsLong then 0.46 else 0.32
	local bodyR = if low then 0.5 else 0.44
	piece(c, "Body", "egg", V(bodyR, bodyR * 0.82, bodyR * 0.9), at(0, bodyY, 0.03), col)
	piece(c, "Belly", "egg", V(bodyR * 0.62, bodyR * 0.58, 0.06), at(0, bodyY - 0.02, -bodyR * 0.43), if f.patches then WHITE else light(col, 0.35))
	-- Its feet (or legs, for a flamingo; tentacles for an octopus).
	if f.tentacles then
		for i = 0, 7 do
			local a = i * math.pi / 4
			piece(c, "Tentacle", "egg", V(0.08, 0.3, 0.08), at(math.cos(a) * 0.17, 0.1, math.sin(a) * 0.17) * CFrame.Angles(math.sin(a) * 0.6, 0, -math.cos(a) * 0.6), shade(col, 0.08))
		end
	elseif legsLong then
		for _, side in { -1, 1 } do
			piece(c, "Leg", "cylinder", V(0.4, 0.035, 0.035), upright(side * 0.07, 0.2, 0), shade(col, 0.2))
			piece(c, "Foot", "egg", V(0.1, 0.03, 0.12), at(side * 0.07, 0.015, -0.03), shade(col, 0.2))
		end
	else
		for _, side in { -1, 1 } do
			local feet = if f.beak then rgb(240, 150, 50) else shade(col, 0.15)
			-- (Build 146) Short legs down to its feet, so it stands on them and doesn't float.
			if bodyY - bodyR * 0.3 > 0.1 then
				rod(c, "Leg", V(side * bodyR * 0.3, bodyY - bodyR * 0.3, -0.02), V(side * bodyR * 0.3, 0.06, -0.05), 0.065, feet)
			end
			piece(c, "Foot", "egg", V(0.15, 0.08, 0.2), at(side * bodyR * 0.3, 0.04, -0.06), feet)
		end
	end
	if f.shell then
		piece(c, "Shell", "egg", V(bodyR * 1.05, bodyR * 0.9, bodyR * 1.0), at(0, bodyY + 0.12, 0.12), two)
		for i = 0, 2 do
			piece(c, "ShellRing", "cylinder", V(0.02, 0.3 - i * 0.09, 0.3 - i * 0.09), at(0, bodyY + 0.14, 0.12 + bodyR * 0.48 + i * 0.005) * CFrame.Angles(0, math.rad(90), 0), shade(two, 0.25))
		end
	end
	if f.spots then
		for _, p in { V(-0.12, bodyY + 0.06, -0.15), V(0.14, bodyY + 0.1, -0.1), V(0.0, bodyY - 0.08, -0.18) } do
			piece(c, "Spot", "egg", V(0.1, 0.08, 0.03), at(p.X, p.Y, p.Z), two)
		end
	end
	-- The head, on its neck.
	local headR = if f.bigEyes then 0.4 elseif low then 0.36 else 0.32
	local headY = bodyY + bodyR * 0.4 + headR * 0.42 + neck * 0.5
	if neck > 0 then
		piece(c, "Neck", "cylinder", V(neck * 0.6, 0.1, 0.1), upright(0, bodyY + bodyR * 0.3 + neck * 0.25, -0.04), col)
	end
	if low and not f.bigEyes then
		headY = bodyY + 0.12
	end
	local headZ = if low then -bodyR * 0.36 else -0.02
	piece(c, "Head", "egg", V(headR, headR * 0.92, headR * 0.9), at(0, headY, headZ), col)
	if f.patches then
		for _, side in { -1, 1 } do
			piece(c, "Patch", "egg", V(headR * 0.36, headR * 0.42, 0.04), at(side * headR * 0.2, headY + headR * 0.04, headZ - headR * 0.41), two)
		end
	end
	if f.mask then
		piece(c, "Mask", "egg", V(headR * 0.95, headR * 0.3, 0.04), at(0, headY + headR * 0.06, headZ - headR * 0.42), two)
	end
	-- Ears.
	local ears = f.ears
	if ears then
		for _, side in { -1, 1 } do
			local ex = side * headR * 0.32
			local ey = headY + headR * 0.42
			if ears == "cat" or ears == "pointed" then
				piece(c, "Ear", "wedge", V(0.04, 0.14, 0.12), at(ex, ey + 0.04, headZ) * CFrame.Angles(0, math.rad(90), 0), if ears == "cat" then col else shade(col, 0.1))
			elseif ears == "round" then
				piece(c, "Ear", "ball", V(0.12, 0.12, 0.12), at(ex * 1.15, ey, headZ), if f.patches then two else shade(col, 0.1))
			elseif ears == "long" then
				piece(c, "Ear", "egg", V(0.07, 0.34, 0.06), at(ex * 0.7, ey + 0.15, headZ + 0.02) * CFrame.Angles(0, 0, math.rad(-side * 8)), col)
				piece(c, "EarIn", "egg", V(0.04, 0.26, 0.02), at(ex * 0.7, ey + 0.15, headZ - 0.015) * CFrame.Angles(0, 0, math.rad(-side * 8)), rgb(250, 190, 200))
			elseif ears == "nub" then
				piece(c, "Ear", "egg", V(0.06, 0.1, 0.05), at(ex, ey, headZ), col)
			end
		end
	end
	if f.tufts then
		for _, side in { -1, 1 } do
			piece(c, "Tuft", "wedge", V(0.03, 0.12, 0.1), at(side * headR * 0.36, headY + headR * 0.48, headZ) * CFrame.Angles(0, math.rad(90), math.rad(-side * 15)), shade(col, 0.2))
		end
	end
	if f.horn then
		for i = 0, 2 do
			piece(c, "Horn", "cylinder", V(0.06, 0.07 - i * 0.02, 0.07 - i * 0.02), upright(0, headY + headR * 0.5 + i * 0.055, headZ - 0.04), GOLD, Enum.Material.Metal)
		end
	end
	if f.horns then
		for _, side in { -1, 1 } do
			piece(c, "Horn", "wedge", V(0.03, 0.14, 0.07), at(side * headR * 0.28, headY + headR * 0.5, headZ + 0.03), rgb(240, 230, 210))
		end
	end
	if f.mane then
		for i = 0, 3 do
			piece(c, "Mane", "ball", V(0.1, 0.1, 0.1), at(0, headY + headR * 0.36 - i * 0.06, headZ + headR * 0.3 + i * 0.04), if i % 2 == 0 then two else light(two, 0.3))
		end
	end
	if f.stalks then
		for _, side in { -1, 1 } do
			piece(c, "Stalk", "cylinder", V(0.16, 0.03, 0.03), upright(side * headR * 0.22, headY + headR * 0.55, headZ), col)
		end
	end
	-- Its snout or beak.
	local faceZ = headZ - headR * 0.45
	if f.beak then
		piece(c, "Beak", "wedge", V(0.1, 0.06, 0.12), at(0, headY - headR * 0.12, faceZ - 0.04) * CFrame.Angles(0, math.rad(180), 0), rgb(245, 160, 50))
	elseif f.snout == "long" then
		piece(c, "Snout", "egg", V(headR * 0.6, headR * 0.34, headR * 0.9), at(0, headY - headR * 0.18, faceZ - headR * 0.2), shade(col, 0.05))
		piece(c, "Nose", "ball", V(0.05, 0.05, 0.05), at(0, headY - headR * 0.06, faceZ - headR * 0.62), INK)
		if f.teeth then
			for i = -1, 1 do
				piece(c, "Tooth", "wedge", V(0.02, 0.03, 0.02), at(i * 0.05, headY - headR * 0.33, faceZ - headR * 0.3), WHITE)
			end
		end
	elseif f.snout == "short" then
		piece(c, "Snout", "egg", V(headR * 0.4, headR * 0.26, headR * 0.3), at(0, headY - headR * 0.18, faceZ), light(col, 0.2))
		piece(c, "Nose", "ball", V(0.045, 0.045, 0.045), at(0, headY - headR * 0.1, faceZ - headR * 0.14), INK)
	elseif not f.tentacles then
		piece(c, "Nose", "egg", V(0.05, 0.035, 0.03), at(0, headY - headR * 0.1, faceZ - 0.005), shade(col, 0.5))
	end
	if f.whiskers then
		for _, side in { -1, 1 } do
			for k = -1, 1 do
				piece(c, "Whisker", "block", V(0.14, 0.006, 0.006), at(side * headR * 0.38, headY - headR * 0.12 + k * 0.025, faceZ + 0.01) * CFrame.Angles(0, 0, math.rad(k * 10 * side)), WHITE)
			end
		end
	end
	-- Wings, a tail, claws, a fan.
	if f.wings then
		for _, side in { -1, 1 } do
			piece(c, "Wing", "egg", V(0.08, bodyR * 0.62, bodyR * 0.7), at(side * bodyR * 0.48, bodyY + 0.04, 0.05) * CFrame.Angles(0, 0, math.rad(side * 12)), if sp.wear and table.find(sp.wear, "sparkles") then light(col, 0.15) else shade(col, 0.12))
		end
	end
	if f.claws then
		for _, side in { -1, 1 } do
			piece(c, "Arm", "cylinder", V(0.18, 0.05, 0.05), at(side * bodyR * 0.55, bodyY + 0.02, -0.08) * CFrame.Angles(0, 0, math.rad(side * 20)), col)
			piece(c, "Claw", "wedge", V(0.05, 0.12, 0.14), at(side * bodyR * 0.72, bodyY + 0.1, -0.1), col)
			piece(c, "Claw", "wedge", V(0.05, 0.08, 0.1), at(side * bodyR * 0.72, bodyY + 0.02, -0.1) * CFrame.Angles(math.rad(180), 0, 0), shade(col, 0.1))
		end
	end
	local tail = f.tail
	if tail == "thin" or tail == "ringed" then
		for i = 0, 3 do
			piece(c, "Tail", "ball", V(0.07, 0.07, 0.07), at(0.04 * i, bodyY - 0.05 + i * 0.07, bodyR * 0.48 + i * 0.05), if tail == "ringed" and i % 2 == 1 then two else col)
		end
	elseif tail == "spike" then
		piece(c, "Tail", "wedge", V(0.05, 0.12, 0.2), at(0, bodyY - 0.08, bodyR * 0.55), two)
	end
	if f.fan then
		for i = -3, 3 do
			local a = math.rad(i * 18)
			piece(c, "Plume", "egg", V(0.12, 0.62, 0.04), at(math.sin(a) * 0.3, bodyY + 0.32 + math.cos(a) * 0.2, bodyR * 0.55) * CFrame.Angles(0, 0, -a), if i % 2 == 0 then two else col)
			piece(c, "Eye", "ball", V(0.05, 0.05, 0.05), at(math.sin(a) * 0.52, bodyY + 0.32 + math.cos(a) * 0.42, bodyR * 0.53), GOLD, Enum.Material.Neon)
		end
	end
	return V(0, headY, faceZ), headR * 0.62, headY + headR * 0.5
end

---------------------------------------------------------------------------------------------------
-- What it wears (placed from its face's middle `fc`, the face's size `r` and the top of it `top`)
---------------------------------------------------------------------------------------------------
local WEAR: { [string]: (c: Ctx, fc: Vector3, r: number, top: number, col: Color3, two: Color3) -> () } = {}

WEAR.tophat = function(c, fc, r, top)
	piece(c, "HatBrim", "cylinder", V(0.025, r * 1.9, r * 1.9), upright(fc.X, top + 0.01, fc.Z + r * 0.4), INK)
	piece(c, "Hat", "cylinder", V(r * 1.2, r * 1.15, r * 1.15), upright(fc.X, top + r * 0.6, fc.Z + r * 0.4), INK)
	piece(c, "HatBand", "cylinder", V(r * 0.22, r * 1.18, r * 1.18), upright(fc.X, top + r * 0.18, fc.Z + r * 0.4), rgb(160, 30, 40))
end
WEAR.crown = function(c, fc, r, top)
	local z = fc.Z + r * 0.45
	piece(c, "CrownBand", "cylinder", V(r * 0.4, r * 1.1, r * 1.1), upright(fc.X, top + r * 0.15, z), GOLD, Enum.Material.Metal)
	for i = 0, 4 do
		local a = i * math.pi * 2 / 5
		local p = V(fc.X + math.cos(a) * r * 0.5, top + r * 0.48, z + math.sin(a) * r * 0.5)
		piece(c, "CrownPoint", "wedge", V(r * 0.12, r * 0.36, r * 0.2), at(p.X, p.Y, p.Z) * CFrame.Angles(0, -a, 0), GOLD, Enum.Material.Metal)
		piece(c, "Jewel", "ball", V(r * 0.12, r * 0.12, r * 0.12), at(p.X, p.Y + r * 0.2, p.Z), if i % 2 == 0 then rgb(220, 40, 70) else rgb(70, 140, 255), Enum.Material.Neon)
	end
end
WEAR.nightcap = function(c, fc, r, top)
	piece(c, "Cap", "egg", V(r * 1.3, r * 0.9, r * 1.2), at(fc.X, top + r * 0.1, fc.Z + r * 0.6) * CFrame.Angles(0, 0, math.rad(-20)), rgb(70, 80, 160))
	piece(c, "Pompom", "ball", V(r * 0.35, r * 0.35, r * 0.35), at(fc.X + r * 0.7, top + r * 0.4, fc.Z + r * 0.6), WHITE)
end
WEAR.postcap = function(c, fc, r, top)
	piece(c, "Cap", "cylinder", V(r * 0.4, r * 1.1, r * 1.1), upright(fc.X, top + r * 0.1, fc.Z + r * 0.4), rgb(40, 60, 140))
	piece(c, "Peak", "egg", V(r * 0.8, r * 0.1, r * 0.5), at(fc.X, top - r * 0.08, fc.Z - r * 0.2), INK)
end
WEAR.helmet = function(c, fc, r)
	local h = piece(c, "Helmet", "ball", V(r * 2.5, r * 2.5, r * 2.5), at(fc.X, fc.Y + r * 0.1, fc.Z + r * 0.55), rgb(200, 230, 255), Enum.Material.Glass)
	h.Transparency = 0.6
	piece(c, "HelmetRing", "cylinder", V(r * 0.2, r * 1.7, r * 1.7), upright(fc.X, fc.Y - r * 1.05, fc.Z + r * 0.55), rgb(220, 220, 230), Enum.Material.Metal)
end
WEAR.visor = function(c, fc, r, top)
	local v = piece(c, "Visor", "egg", V(r * 1.6, r * 0.12, r * 0.9), at(fc.X, top - r * 0.1, fc.Z - r * 0.15), rgb(60, 180, 90))
	v.Transparency = 0.25
end
WEAR.moustache = function(c, fc, r)
	for _, side in { -1, 1 } do
		piece(c, "Moustache", "egg", V(r * 0.7, r * 0.24, r * 0.16), at(fc.X + side * r * 0.32, fc.Y - r * 0.2, fc.Z - r * 0.05) * CFrame.Angles(0, 0, math.rad(side * 14)), rgb(70, 46, 34))
		piece(c, "Curl", "ball", V(r * 0.16, r * 0.16, r * 0.16), at(fc.X + side * r * 0.68, fc.Y - r * 0.06, fc.Z - r * 0.05), rgb(70, 46, 34))
	end
end
WEAR.monocle = function(c, fc, r)
	local m = piece(c, "Monocle", "cylinder", V(r * 0.05, r * 0.62, r * 0.62), at(fc.X + r * 0.42, fc.Y + r * 0.12, fc.Z - r * 0.32) * CFrame.Angles(0, math.rad(90), 0), GOLD, Enum.Material.Metal)
	m.Transparency = 0.1
	piece(c, "Chain", "block", V(r * 0.03, r * 0.6, r * 0.03), at(fc.X + r * 0.6, fc.Y - r * 0.25, fc.Z - r * 0.3), GOLD, Enum.Material.Metal)
end
WEAR.goggles = function(c, fc, r)
	for _, side in { -1, 1 } do
		piece(c, "Goggle", "cylinder", V(r * 0.2, r * 0.5, r * 0.5), at(fc.X + side * r * 0.42, fc.Y + r * 0.62, fc.Z - r * 0.15) * CFrame.Angles(0, math.rad(90), 0), rgb(120, 90, 60), Enum.Material.Metal)
		piece(c, "Lens", "cylinder", V(r * 0.05, r * 0.38, r * 0.38), at(fc.X + side * r * 0.42, fc.Y + r * 0.62, fc.Z - r * 0.26) * CFrame.Angles(0, math.rad(90), 0), rgb(120, 200, 255), Enum.Material.Glass)
	end
	piece(c, "Strap", "block", V(r * 2.0, r * 0.12, r * 0.08), at(fc.X, fc.Y + r * 0.62, fc.Z + r * 0.3), rgb(60, 40, 30))
end
WEAR.mask = function(c, fc, r)
	piece(c, "Mask", "egg", V(r * 1.5, r * 0.5, r * 0.12), at(fc.X, fc.Y + r * 0.14, fc.Z - r * 0.12), rgb(40, 20, 60))
	piece(c, "MaskTrim", "egg", V(r * 1.56, r * 0.06, r * 0.1), at(fc.X, fc.Y + r * 0.38, fc.Z - r * 0.12), GOLD, Enum.Material.Metal)
end
WEAR.bowtie = function(c, fc, r)
	local y = fc.Y - r * 1.25
	for _, side in { -1, 1 } do
		piece(c, "Bowtie", "wedge", V(r * 0.12, r * 0.34, r * 0.36), at(fc.X + side * r * 0.2, y, fc.Z + r * 0.05) * CFrame.Angles(0, math.rad(side * 90), 0), rgb(170, 20, 40))
	end
	piece(c, "Knot", "ball", V(r * 0.16, r * 0.16, r * 0.16), at(fc.X, y, fc.Z), rgb(130, 14, 30))
end
WEAR.tie = function(c, fc, r)
	piece(c, "Tie", "block", V(r * 0.24, r * 0.9, r * 0.06), at(fc.X, fc.Y - r * 1.6, fc.Z + r * 0.02) * CFrame.Angles(0, 0, math.rad(3)), rgb(150, 20, 36))
	piece(c, "Knot", "ball", V(r * 0.22, r * 0.22, r * 0.22), at(fc.X, fc.Y - r * 1.12, fc.Z + r * 0.02), rgb(120, 14, 28))
end
WEAR.scarf = function(c, fc, r)
	piece(c, "Scarf", "cylinder", V(r * 0.3, r * 1.9, r * 1.9), upright(fc.X, fc.Y - r * 1.0, fc.Z + r * 0.6), rgb(220, 50, 50))
	piece(c, "ScarfEnd", "block", V(r * 0.3, r * 0.9, r * 0.08), at(fc.X + r * 0.6, fc.Y - r * 1.4, fc.Z + r * 1.4) * CFrame.Angles(math.rad(-40), 0, 0), rgb(220, 50, 50))
end
WEAR.pearls = function(c, fc, r)
	for i = 0, 8 do
		local a = math.rad(-80 + i * 20)
		piece(c, "Pearl", "ball", V(r * 0.16, r * 0.16, r * 0.16), at(fc.X + math.sin(a) * r * 0.75, fc.Y - r * 1.2 - math.cos(a) * r * 0.2, fc.Z + r * 0.05 + (1 - math.cos(a)) * r * 0.2), rgb(250, 246, 240))
	end
end
WEAR.dress = function(c, fc, r, _top, _col, two)
	piece(c, "Dress", "cylinder", V(r * 1.2, r * 2.6, r * 2.6), upright(fc.X, fc.Y - r * 2.2, fc.Z + r * 0.7), two)
	piece(c, "DressTrim", "cylinder", V(r * 0.12, r * 2.7, r * 2.7), upright(fc.X, fc.Y - r * 2.8, fc.Z + r * 0.7), WHITE)
end
WEAR.waistcoat = function(c, fc, r, _top, _col, two)
	piece(c, "Waistcoat", "egg", V(r * 2.2, r * 1.8, r * 0.4), at(fc.X, fc.Y - r * 2.0, fc.Z + r * 0.15), two)
	for i = 0, 2 do
		piece(c, "Button", "ball", V(r * 0.12, r * 0.12, r * 0.12), at(fc.X, fc.Y - r * 1.6 - i * r * 0.3, fc.Z - r * 0.05), GOLD, Enum.Material.Metal)
	end
end
WEAR.cape = function(c, fc, r)
	piece(c, "Cape", "block", V(r * 2.2, r * 2.0, r * 0.08), at(fc.X, fc.Y - r * 1.0, fc.Z + r * 1.8) * CFrame.Angles(math.rad(-12), 0, 0), rgb(150, 20, 50))
	piece(c, "CapeFur", "egg", V(r * 2.3, r * 0.3, r * 0.6), at(fc.X, fc.Y - r * 0.1, fc.Z + r * 1.4), WHITE)
end
WEAR.tutu = function(c, fc, r)
	for i = 0, 1 do
		local t = piece(c, "Tutu", "cylinder", V(r * 0.16, r * 2.6 - i * 0.3 * r, r * 2.6 - i * 0.3 * r), upright(fc.X, fc.Y - r * 1.9 + i * r * 0.12, fc.Z + r * 0.6), rgb(255, 170, 210), Enum.Material.Neon)
		t.Transparency = 0.35
	end
end
WEAR.mic = function(c, fc, r)
	piece(c, "Mic", "cylinder", V(r * 0.7, r * 0.16, r * 0.16), at(fc.X + r * 1.5, fc.Y - r * 0.6, fc.Z - r * 0.2) * CFrame.Angles(0, 0, math.rad(70)), INK)
	piece(c, "MicHead", "ball", V(r * 0.36, r * 0.36, r * 0.36), at(fc.X + r * 1.38, fc.Y - r * 0.2, fc.Z - r * 0.2), rgb(190, 190, 200), Enum.Material.Metal)
end
WEAR.baton = function(c, fc, r)
	piece(c, "Baton", "cylinder", V(r * 1.4, r * 0.06, r * 0.06), at(fc.X + r * 1.6, fc.Y + r * 0.2, fc.Z - r * 0.3) * CFrame.Angles(0, 0, math.rad(50)), WHITE)
end
WEAR.flex = function(_c, _fc, _r) end -- (its arms: limbs(flex))
WEAR.cone = function(c, fc, r)
	piece(c, "Cone", "cylinder", V(r * 0.6, r * 0.32, r * 0.32), at(fc.X + r * 1.6, fc.Y - r * 1.2, fc.Z - r * 0.2) * CFrame.Angles(0, 0, math.rad(90)), rgb(210, 150, 80))
	piece(c, "Scoop", "ball", V(r * 0.42, r * 0.42, r * 0.42), at(fc.X + r * 1.6, fc.Y - r * 0.82, fc.Z - r * 0.2), rgb(250, 200, 220))
end
WEAR.keys = function(c, fc, r)
	piece(c, "Keyboard", "block", V(r * 2.2, r * 0.16, r * 0.6), at(fc.X, fc.Y - r * 2.4, fc.Z - r * 1.0), INK)
	for i = -4, 4 do
		piece(c, "Key", "block", V(r * 0.2, r * 0.05, r * 0.4), at(fc.X + i * r * 0.23, fc.Y - r * 2.3, fc.Z - r * 1.05), WHITE)
	end
end
WEAR.jetpack = function(c, fc, r)
	for _, side in { -1, 1 } do
		local x = fc.X + side * r * 0.5
		piece(c, "Jet", "cylinder", V(r * 1.4, r * 0.5, r * 0.5), upright(x, fc.Y - r * 0.8, fc.Z + r * 2.4), rgb(200, 200, 210), Enum.Material.Metal)
		local flame = piece(c, "Flame", "egg", V(r * 0.36, r * 0.7, r * 0.36), at(x, fc.Y - r * 1.85, fc.Z + r * 2.4), rgb(255, 150, 40), Enum.Material.Neon)
		flame.Transparency = 0.2
	end
end
WEAR.wings = function(c, fc, r)
	for _, side in { -1, 1 } do
		piece(c, "Wing", "egg", V(r * 2.0, r * 1.1, r * 0.16), at(fc.X + side * r * 1.9, fc.Y + r * 0.6, fc.Z + r * 0.8) * CFrame.Angles(0, 0, math.rad(side * 25)), WHITE)
	end
end
WEAR.swirl = function(c, fc, r)
	for i = 0, 5 do
		local a = i * math.pi / 3
		local s = piece(c, "Swirl", "ball", V(r * 0.22, r * 0.22, r * 0.22), at(fc.X + math.cos(a) * r * 2.2, fc.Y - r * (1.6 - i * 0.18), fc.Z + r * 0.6 + math.sin(a) * r * 2.2), rgb(180, 220, 255), Enum.Material.Neon)
		s.Transparency = 0.4
	end
end
WEAR.bolt = function(c, fc, r)
	piece(c, "Bolt", "wedge", V(r * 0.12, r * 0.7, r * 0.4), at(fc.X + r * 1.2, fc.Y + r * 1.4, fc.Z) * CFrame.Angles(0, 0, math.rad(20)), rgb(255, 220, 60), Enum.Material.Neon)
	piece(c, "Bolt", "wedge", V(r * 0.12, r * 0.7, r * 0.4), at(fc.X + r * 1.0, fc.Y + r * 0.8, fc.Z) * CFrame.Angles(math.rad(180), 0, math.rad(20)), rgb(255, 220, 60), Enum.Material.Neon)
end
WEAR.ghost = function(c, fc, r)
	for i = 0, 2 do
		local g = piece(c, "Wisp", "egg", V(r * (0.7 - i * 0.15), r * (0.9 - i * 0.2), r * 0.6), at(fc.X - r * 1.5 - i * r * 0.4, fc.Y + r * (0.8 + i * 0.5), fc.Z + r * 0.8), WHITE, Enum.Material.Neon)
		g.Transparency = 0.6 + i * 0.1
	end
end
WEAR.sparkles = function(c, fc, r)
	for i = 0, 4 do
		local a = i * math.pi * 2 / 5
		piece(c, "Sparkle", "ball", V(r * 0.16, r * 0.16, r * 0.16), at(fc.X + math.cos(a) * r * 2.4, fc.Y + r * 1.4 + math.sin(a * 2) * r * 0.3, fc.Z + math.sin(a) * r * 2.4), rgb(255, 230, 140), Enum.Material.Neon)
	end
end
WEAR.snow = function(c, fc, r)
	for i = 0, 4 do
		local a = i * math.pi * 2 / 5
		local f = piece(c, "Snowflake", "block", V(r * 0.16, r * 0.02, r * 0.16), at(fc.X + math.cos(a) * r * 2.2, fc.Y + r * 1.2 + (i % 2) * r * 0.4, fc.Z + math.sin(a) * r * 2.2) * CFrame.Angles(0, a, math.rad(45)), rgb(220, 240, 255), Enum.Material.Neon)
		f.Transparency = 0.2
	end
end
WEAR.moon = function(c, fc, r)
	piece(c, "Moon", "ball", V(r * 0.6, r * 0.6, r * 0.6), at(fc.X - r * 1.6, fc.Y + r * 1.8, fc.Z + r * 0.4), rgb(250, 236, 170), Enum.Material.Neon)
	piece(c, "MoonShade", "ball", V(r * 0.56, r * 0.56, r * 0.56), at(fc.X - r * 1.42, fc.Y + r * 1.9, fc.Z + r * 0.35), rgb(40, 40, 90))
end
WEAR.jewels = function(c, fc, r)
	for i = -1, 1 do
		piece(c, "Jewel", "ball", V(r * 0.22, r * 0.22, r * 0.22), at(fc.X + i * r * 0.5, fc.Y - r * 1.15, fc.Z + r * 0.02), if i == 0 then rgb(220, 40, 70) else rgb(70, 160, 255), Enum.Material.Neon)
	end
end
WEAR.gem = function(c, fc, r)
	local g = piece(c, "Diamond", "wedge", V(r * 0.5, r * 0.5, r * 0.5), at(fc.X + r * 1.5, fc.Y - r * 0.9, fc.Z - r * 0.3), rgb(180, 230, 255), Enum.Material.Glass)
	g.Transparency = 0.15
end
WEAR.flower = function(c, fc, r)
	for i = 0, 4 do
		local a = i * math.pi * 2 / 5
		piece(c, "Petal", "ball", V(r * 0.26, r * 0.26, r * 0.26), at(fc.X - r * 0.9 + math.cos(a) * r * 0.22, fc.Y + r * 1.0 + math.sin(a) * r * 0.22, fc.Z), rgb(255, 170, 200))
	end
	piece(c, "FlowerHeart", "ball", V(r * 0.2, r * 0.2, r * 0.2), at(fc.X - r * 0.9, fc.Y + r * 1.0, fc.Z - r * 0.06), rgb(255, 220, 90))
end
WEAR.candle = function(c, _fc, _r, top)
	piece(c, "Candle", "cylinder", V(0.14, 0.06, 0.06), upright(0, top + 0.07, 0), rgb(250, 246, 230))
	local flame = piece(c, "Flame", "egg", V(0.05, 0.09, 0.05), at(0, top + 0.19, 0), rgb(255, 180, 60), Enum.Material.Neon)
	local glow = Instance.new("PointLight")
	glow.Color = rgb(255, 190, 110)
	glow.Brightness = 0.8
	glow.Range = 8
	glow.Parent = flame
end
WEAR.letters = function(c, fc, r)
	for i = 0, 2 do
		piece(c, "Letter", "block", V(r * 0.7, r * 0.46, r * 0.04), at(fc.X + r * (1.4 + i * 0.1), fc.Y - r * (0.6 + i * 0.4), fc.Z - r * 0.3) * CFrame.Angles(0, 0, math.rad(-10 + i * 12)), WHITE)
	end
end
WEAR.tray = function(c, fc, r)
	piece(c, "Tray", "cylinder", V(r * 0.08, r * 1.6, r * 1.6), upright(fc.X + r * 1.8, fc.Y + r * 0.3, fc.Z - r * 0.2), rgb(200, 200, 210), Enum.Material.Metal)
	piece(c, "Cloche", "ball", V(r * 0.9, r * 0.9, r * 0.9), at(fc.X + r * 1.8, fc.Y + r * 0.55, fc.Z - r * 0.2), rgb(220, 220, 230), Enum.Material.Metal)
end
WEAR.briefcase = function(c, fc, r)
	piece(c, "Briefcase", "block", V(r * 1.1, r * 0.8, r * 0.3), at(fc.X + r * 1.8, fc.Y - r * 2.2, fc.Z - r * 0.2), rgb(60, 40, 30), Enum.Material.Leather)
	piece(c, "Clasp", "block", V(r * 0.2, r * 0.1, r * 0.05), at(fc.X + r * 1.8, fc.Y - r * 1.95, fc.Z - r * 0.37), GOLD, Enum.Material.Metal)
end
WEAR.bag = function(c, fc, r)
	piece(c, "Swag", "ball", V(r * 1.0, r * 1.0, r * 1.0), at(fc.X - r * 1.4, fc.Y - r * 1.6, fc.Z + r * 0.6), rgb(230, 222, 200))
	piece(c, "Dollar", "block", V(r * 0.3, r * 0.4, r * 0.04), at(fc.X - r * 1.4, fc.Y - r * 1.6, fc.Z + r * 0.08), rgb(60, 140, 70))
end
WEAR.coins = function(c, fc, r)
	for i = 0, 3 do
		piece(c, "Coin", "cylinder", V(r * 0.08, r * 0.5, r * 0.5), upright(fc.X + r * (1.4 + (i % 2) * 0.05), fc.Y - r * 2.6 + i * r * 0.1, fc.Z - r * 0.4), GOLD, Enum.Material.Metal)
	end
end
WEAR.cash = function(c, fc, r)
	for i = 0, 2 do
		piece(c, "Note", "block", V(r * 0.9, r * 0.08, r * 0.45), at(fc.X + r * 1.6, fc.Y - r * 1.6 + i * r * 0.09, fc.Z - r * 0.3), rgb(80, 160, 90))
	end
end

---------------------------------------------------------------------------------------------------
-- (Build 146) The real brainrots (shared/Roster): each built to its own shape, not on the house's
-- round body; with the eyes of its own kind (a shark's are black beads, a crocodile's and a cat's
-- are slit, a ballerina's have lashes), its own limbs (a shark's trainers, a cactus's sandals, a
-- goose's webbed feet), and no hat or wear but what it really has.
---------------------------------------------------------------------------------------------------
-- The body's own frame, turned a little so a long animal shows its side as well as its face.
local function frame(yaw: number): (CFrame, (number, number, number) -> Vector3, (number, number, number, CFrame?) -> CFrame)
	local F = CFrame.Angles(0, math.rad(yaw), 0)
	local function P(x: number, y: number, z: number): Vector3
		return F * V(x, y, z)
	end
	local function O(x: number, y: number, z: number, rot: CFrame?): CFrame
		return CFrame.new(F * V(x, y, z)) * F.Rotation * (rot or CFrame.new())
	end
	return F, P, O
end

-- Tralalero Tralala: a blue shark standing on three legs, in trainers.
BODIES.tralalero = function(c, _sp, _col, _two)
	local _, P, O = frame(-28)
	local BLUE, BELLY, SHOE = rgb(78, 124, 190), rgb(238, 240, 244), rgb(36, 92, 214)
	piece(c, "Body", "egg", V(0.46, 0.46, 1.04), O(0, 0.58, 0.04), BLUE)
	piece(c, "Belly", "egg", V(0.38, 0.3, 0.9), O(0, 0.5, -0.02), BELLY)
	piece(c, "Snout", "egg", V(0.3, 0.26, 0.38), O(0, 0.58, -0.4), BLUE)
	piece(c, "Tail", "egg", V(0.18, 0.2, 0.46), O(0, 0.62, 0.56, CFrame.Angles(math.rad(12), 0, 0)), BLUE)
	piece(c, "Fin", "wedge", V(0.04, 0.34, 0.2), O(0, 0.8, 0.76, CFrame.Angles(math.rad(20), 0, 0)), BLUE)
	piece(c, "Fin", "wedge", V(0.04, 0.2, 0.14), O(0, 0.5, 0.76, CFrame.Angles(math.rad(-20), 0, 0) * CFrame.Angles(0, 0, math.pi)), shade(BLUE, 0.1))
	piece(c, "Dorsal", "wedge", V(0.05, 0.3, 0.3), O(0, 0.92, 0.1, CFrame.Angles(math.rad(10), 0, 0)), BLUE)
	for _, side in { -1, 1 } do
		piece(c, "Fin", "wedge", V(0.03, 0.2, 0.22), O(side * 0.24, 0.45, -0.08, CFrame.Angles(0, 0, math.rad(side * 60)) * CFrame.Angles(math.rad(25), 0, 0)), shade(BLUE, 0.12))
		for i = 0, 2 do
			piece(c, "Gill", "block", V(0.02, 0.11, 0.012), O(side * 0.19, 0.58, -0.25 + i * 0.045), shade(BLUE, 0.4))
		end
		eyeAt(c, P(side * 0.125, 0.64, -0.38), P(side, 0.1, -0.7) - P(0, 0, 0), 0.06)
	end
	piece(c, "Mouth", "egg", V(0.22, 0.05, 0.16), O(0, 0.5, -0.44), rgb(90, 30, 40))
	for i = -2, 2 do
		piece(c, "Tooth", "wedge", V(0.022, 0.035, 0.025), O(i * 0.04, 0.515, -0.5 + math.abs(i) * 0.02, CFrame.Angles(0, 0, math.pi)), WHITE)
	end
	-- Three legs, in the house's finest trainers.
	for _, l in { { -0.1, -0.12 }, { 0.1, -0.12 }, { 0, 0.26 } } do
		local x, z = l[1], l[2]
		bent(c, "Leg", { P(x, 0.44, z), P(x, 0.24, z - 0.03), P(x, 0.09, z) }, 0.075, SKIN)
		rod(c, "Sock", P(x, 0.11, z), P(x, 0.06, z), 0.085, WHITE)
		piece(c, "Shoe", "egg", V(0.12, 0.08, 0.2), O(x, 0.045, z - 0.04), SHOE)
		piece(c, "Sole", "block", V(0.125, 0.025, 0.21), O(x, 0.012, z - 0.04), WHITE)
		piece(c, "Stripe", "block", V(0.13, 0.02, 0.07), O(x, 0.05, z - 0.02), WHITE)
	end
	return P(0, 0.6, -0.5), 0, 1.06
end

-- Bombardiro Crocodilo: a crocodile's head on a bomber.
BODIES.bombardiro = function(c, _sp, _col, _two)
	local _, P, O = frame(-28)
	local OLIVE, GREEN, JAW, METAL = rgb(96, 112, 80), rgb(80, 142, 72), rgb(196, 200, 140), rgb(130, 136, 140)
	piece(c, "Fuselage", "egg", V(0.32, 0.32, 1.0), O(0, 0.42, 0.22), OLIVE)
	piece(c, "Tailcone", "egg", V(0.18, 0.18, 0.44), O(0, 0.47, 0.72), OLIVE)
	rod(c, "Band", P(0, 0.42, 0.5), P(0, 0.42, 0.54), 0.262, rgb(220, 210, 170))
	rod(c, "Collar", P(0, 0.43, -0.2), P(0, 0.43, -0.24), 0.31, METAL, Enum.Material.Metal)
	piece(c, "Head", "egg", V(0.3, 0.26, 0.32), O(0, 0.46, -0.32), GREEN)
	piece(c, "Jaw", "egg", V(0.22, 0.11, 0.52), O(0, 0.47, -0.6), GREEN)
	piece(c, "Jaw", "egg", V(0.2, 0.08, 0.46), O(0, 0.385, -0.56), JAW)
	piece(c, "Mouth", "block", V(0.16, 0.04, 0.36), O(0, 0.425, -0.56), rgb(150, 50, 60))
	piece(c, "Snout", "egg", V(0.12, 0.06, 0.08), O(0, 0.5, -0.82), GREEN)
	for _, side in { -1, 1 } do
		for i = 0, 4 do
			piece(c, "Tooth", "wedge", V(0.018, 0.035, 0.022), O(side * 0.085, 0.43, -0.42 - i * 0.07, CFrame.Angles(0, 0, math.pi)), WHITE)
		end
		piece(c, "Nostril", "ball", V(0.03, 0.03, 0.03), O(side * 0.035, 0.525, -0.83), rgb(40, 60, 40))
		piece(c, "Brow", "egg", V(0.1, 0.09, 0.11), O(side * 0.08, 0.59, -0.36), GREEN)
		eyeAt(c, P(side * 0.08, 0.6, -0.4), P(side * 0.3, 0.1, -1) - P(0, 0, 0), 0.07, rgb(230, 200, 60), true)
		-- A wing's engine and propeller, a bomb under it.
		rod(c, "Engine", P(side * 0.34, 0.42, -0.06), P(side * 0.34, 0.42, 0.3), 0.12, METAL, Enum.Material.Metal)
		piece(c, "Spinner", "ball", V(0.07, 0.07, 0.07), O(side * 0.34, 0.42, -0.08), rgb(60, 60, 64))
		for _, a in { 20, 110 } do
			piece(c, "Blade", "block", V(0.03, 0.3, 0.012), O(side * 0.34, 0.42, -0.1, CFrame.Angles(0, 0, math.rad(a))), rgb(50, 50, 54))
		end
		piece(c, "Bomb", "egg", V(0.08, 0.08, 0.22), O(side * 0.18, 0.32, 0.18), rgb(60, 64, 60))
		piece(c, "BombFin", "block", V(0.1, 0.01, 0.04), O(side * 0.18, 0.32, 0.3), rgb(60, 64, 60))
		piece(c, "Wheel", "cylinder", V(0.05, 0.13, 0.13), O(side * 0.16, 0.065, 0.02), INK)
		rod(c, "Strut", P(side * 0.16, 0.065, 0.02), P(side * 0.13, 0.3, 0.04), 0.03, METAL, Enum.Material.Metal)
		piece(c, "Wingtip", "egg", V(0.1, 0.035, 0.26), O(side * 0.55, 0.44, 0.16), OLIVE)
	end
	for i = 0, 2 do
		piece(c, "Scute", "egg", V(0.05, 0.04, 0.07), O(0, 0.585 - i * 0.01, -0.24 + i * 0.09), shade(GREEN, 0.2))
	end
	piece(c, "Wing", "block", V(1.1, 0.035, 0.26), O(0, 0.44, 0.16), OLIVE)
	piece(c, "Fin", "wedge", V(0.03, 0.26, 0.22), O(0, 0.66, 0.84), OLIVE)
	piece(c, "Stabiliser", "block", V(0.44, 0.025, 0.14), O(0, 0.5, 0.88), OLIVE)
	piece(c, "Wheel", "cylinder", V(0.03, 0.07, 0.07), O(0, 0.035, 0.8), INK)
	rod(c, "Strut", P(0, 0.035, 0.8), P(0, 0.4, 0.76), 0.025, METAL, Enum.Material.Metal)
	return P(0, 0.5, -0.6), 0, 0.8
end

-- Ballerina Cappuccina: a prima ballerina with a cappuccino for a head, arms raised over it.
BODIES.ballerina = function(c, _sp, _col, _two)
	local PINK, TUTU, TUTU2, TIGHTS = rgb(240, 140, 180), rgb(255, 176, 204), rgb(255, 210, 226), rgb(252, 214, 214)
	for _, side in { -1, 1 } do
		piece(c, "Shoe", "egg", V(0.05, 0.1, 0.06), at(side * 0.045, 0.05, 0), rgb(250, 170, 190))
		rod(c, "Leg", V(side * 0.045, 0.09, 0), V(side * 0.05, 0.4, 0), 0.05, TIGHTS)
		bent(c, "Arm", { V(side * 0.08, 0.6, 0), V(side * 0.17, 0.76, 0), V(side * 0.06, 0.95, 0) }, 0.034, SKIN)
		piece(c, "Hand", "ball", V(0.045, 0.045, 0.045), at(side * 0.055, 0.96, 0), SKIN)
	end
	piece(c, "Tutu", "cylinder", V(0.05, 0.58, 0.58), upright(0, 0.42, 0), TUTU)
	piece(c, "Tutu", "cylinder", V(0.04, 0.5, 0.5), upright(0, 0.45, 0), TUTU2)
	for i = 0, 9 do
		local a = i * math.pi / 5
		piece(c, "Ruffle", "egg", V(0.08, 0.05, 0.12), at(math.cos(a) * 0.28, 0.41, math.sin(a) * 0.28) * CFrame.Angles(0, -a, 0), if i % 2 == 0 then TUTU2 else TUTU)
	end
	piece(c, "Bodice", "egg", V(0.17, 0.2, 0.13), at(0, 0.53, 0), PINK)
	rod(c, "Neck", V(0, 0.6, 0), V(0, 0.67, 0), 0.05, SKIN)
	-- The cup, her head: foam on top, a heart in it, a handle at her side.
	piece(c, "Cup", "cylinder", V(0.03, 0.15, 0.15), upright(0, 0.67, 0), WHITE)
	piece(c, "Cup", "cylinder", V(0.16, 0.2, 0.2), upright(0, 0.75, 0), WHITE)
	piece(c, "Rim", "cylinder", V(0.015, 0.21, 0.21), upright(0, 0.832, 0), WHITE)
	piece(c, "Coffee", "cylinder", V(0.01, 0.18, 0.18), upright(0, 0.836, 0), rgb(150, 96, 56))
	piece(c, "Foam", "cylinder", V(0.012, 0.14, 0.14), upright(0, 0.838, 0), rgb(240, 222, 190))
	for _, side in { -1, 1 } do
		piece(c, "Heart", "egg", V(0.03, 0.01, 0.04), at(side * 0.011, 0.845, 0.004) * CFrame.Angles(0, math.rad(side * 35), 0), rgb(150, 96, 56))
	end
	bent(c, "Handle", { V(0.1, 0.79, 0), V(0.15, 0.78, 0), V(0.15, 0.72, 0), V(0.1, 0.71, 0) }, 0.022, WHITE)
	for _, side in { -1, 1 } do
		local e = V(side * 0.045, 0.765, -0.095)
		eyeAt(c, e, V(0, 0, -1), 0.055, rgb(110, 70, 40))
		for k = -1, 1 do
			piece(c, "Lash", "block", V(0.008, 0.022, 0.006), at(e.X + side * 0.014 + k * 0.012, e.Y + 0.034, e.Z - 0.012) * CFrame.Angles(0, 0, math.rad(-side * 20 - k * 15)), INK)
		end
		piece(c, "Blush", "egg", V(0.03, 0.015, 0.01), at(side * 0.07, 0.735, -0.098), rgb(255, 140, 150), Enum.Material.Neon).Transparency = 0.5
	end
	piece(c, "Lips", "egg", V(0.045, 0.022, 0.02), at(0, 0.715, -0.1), rgb(210, 40, 70))
	-- The Ballroom's queen: a little tiara at the back of the cup.
	for i = -1, 1 do
		piece(c, "Tiara", "wedge", V(0.02, 0.04 - math.abs(i) * 0.012, 0.03), at(i * 0.035, 0.85 + (0.02 - math.abs(i) * 0.006), 0.07) * CFrame.Angles(0, math.rad(180), 0), GOLD, Enum.Material.Metal)
	end
	return V(0, 0.76, -0.1), 0, 0.98
end

-- Cappuccino Assassino: a cappuccino in a ninja's mask and headband, with two swords.
BODIES.assassino = function(c, _sp, _col, _two)
	local NINJA, STEEL = rgb(30, 28, 34), rgb(226, 232, 240)
	for _, side in { -1, 1 } do
		rod(c, "Leg", V(side * 0.08, 0.24, 0), V(side * 0.09, 0.06, 0), 0.07, NINJA)
		piece(c, "Tabi", "egg", V(0.1, 0.06, 0.15), at(side * 0.09, 0.03, -0.02), NINJA)
	end
	piece(c, "Cup", "cylinder", V(0.06, 0.38, 0.38), upright(0, 0.22, 0), WHITE)
	piece(c, "Cup", "cylinder", V(0.44, 0.44, 0.44), upright(0, 0.46, 0), WHITE)
	piece(c, "Mask", "cylinder", V(0.13, 0.452, 0.452), upright(0, 0.31, 0), NINJA)
	piece(c, "Headband", "cylinder", V(0.06, 0.452, 0.452), upright(0, 0.635, 0), NINJA)
	piece(c, "Knot", "ball", V(0.06, 0.06, 0.06), at(0.06, 0.63, 0.22), NINJA)
	piece(c, "BandTail", "block", V(0.04, 0.2, 0.012), at(0.08, 0.55, 0.24) * CFrame.Angles(math.rad(-30), 0, math.rad(20)), NINJA)
	piece(c, "BandTail", "block", V(0.04, 0.18, 0.012), at(0.13, 0.54, 0.25) * CFrame.Angles(math.rad(-20), 0, math.rad(35)), NINJA)
	piece(c, "Rim", "cylinder", V(0.03, 0.46, 0.46), upright(0, 0.68, 0), WHITE)
	piece(c, "Coffee", "cylinder", V(0.01, 0.4, 0.4), upright(0, 0.692, 0), rgb(120, 76, 44))
	piece(c, "Foam", "cylinder", V(0.012, 0.3, 0.3), upright(0, 0.695, 0), rgb(240, 222, 190))
	piece(c, "Swirl", "cylinder", V(0.012, 0.1, 0.1), upright(0.03, 0.697, 0.02), rgb(170, 120, 80))
	for _, side in { -1, 1 } do
		local e = V(side * 0.085, 0.49, -0.205)
		eyeAt(c, e, V(0, 0, -1), 0.09, rgb(140, 70, 30))
		browAt(c, e, V(0, 0, -1), 0.085, side * 22, NINJA)
	end
	-- A sword raised in the right hand, one low in the left.
	bent(c, "Arm", { V(0.22, 0.46, 0), V(0.34, 0.5, -0.04), V(0.36, 0.62, -0.1) }, 0.065, NINJA)
	piece(c, "Hand", "ball", V(0.08, 0.08, 0.08), at(0.36, 0.63, -0.1), NINJA)
	rod(c, "Hilt", V(0.355, 0.56, -0.096), V(0.368, 0.7, -0.106), 0.03, INK)
	piece(c, "Guard", "cylinder", V(0.015, 0.08, 0.08), at(0.37, 0.71, -0.108) * CFrame.Angles(0, 0, math.rad(90 + 10)), GOLD, Enum.Material.Metal)
	blade(c, "Blade", V(0.372, 0.72, -0.11), V(0.43, 1.02, -0.15), 0.04, STEEL)
	bent(c, "Arm", { V(-0.22, 0.46, 0), V(-0.33, 0.38, -0.06), V(-0.32, 0.36, -0.18) }, 0.065, NINJA)
	piece(c, "Hand", "ball", V(0.08, 0.08, 0.08), at(-0.32, 0.36, -0.18), NINJA)
	rod(c, "Hilt", V(-0.28, 0.4, -0.16), V(-0.36, 0.32, -0.2), 0.03, INK)
	blade(c, "Blade", V(-0.37, 0.31, -0.205), V(-0.6, 0.12, -0.31), 0.04, STEEL)
	return V(0, 0.49, -0.22), 0, 1.02
end

-- Chimpanzini Bananini: a chimp in a banana, half peeled, arms up.
BODIES.chimpanzini = function(c, _sp, _col, _two)
	local BAN, BANG, FUR, FACE = rgb(246, 214, 70), rgb(196, 204, 70), rgb(84, 56, 40), rgb(214, 170, 130)
	for _, side in { -1, 1 } do
		rod(c, "Leg", V(side * 0.08, 0.12, 0), V(side * 0.1, 0.04, -0.02), 0.06, FUR)
		piece(c, "Foot", "egg", V(0.1, 0.05, 0.14), at(side * 0.1, 0.025, -0.05), FACE)
	end
	local stack: { { number } } = { { 0.03, 0.16, 0.3 }, { 0.0, 0.3, 0.31 }, { -0.01, 0.44, 0.3 }, { 0.0, 0.56, 0.28 } }
	for i, s in stack do
		piece(c, "Banana", "egg", V(s[3], 0.24, s[3] * 0.92), at(s[1], s[2], 0) * CFrame.Angles(0, 0, math.rad((i - 2.5) * -5)), if i == 1 then BANG else BAN)
	end
	for _, p in { V(0.1, 0.32, -0.12), V(-0.08, 0.22, -0.12), V(0.06, 0.46, -0.13) } do
		piece(c, "Speck", "egg", V(0.03, 0.02, 0.01), at(p.X, p.Y, p.Z), rgb(120, 90, 40))
	end
	-- The peel, open at the top in three.
	for _, deg in { -55, 55, 180 } do
		local a = math.rad(deg)
		local p = V(math.sin(a) * 0.16, 0.6, -math.cos(a) * 0.16)
		local rot = CFrame.Angles(0, -a, 0) * CFrame.Angles(math.rad(20), 0, 0)
		piece(c, "Peel", "egg", V(0.12, 0.3, 0.05), CFrame.new(p) * rot, BAN)
		piece(c, "PeelIn", "egg", V(0.09, 0.25, 0.03), CFrame.new(p * 0.9 + V(0, 0, 0)) * rot, rgb(250, 240, 200))
	end
	piece(c, "Chest", "egg", V(0.24, 0.16, 0.22), at(0, 0.66, 0), FUR)
	piece(c, "Head", "egg", V(0.28, 0.26, 0.26), at(0, 0.82, 0), FUR)
	piece(c, "Face", "egg", V(0.2, 0.12, 0.06), at(0, 0.85, -0.11), FACE)
	piece(c, "Muzzle", "egg", V(0.18, 0.13, 0.12), at(0, 0.765, -0.1), FACE)
	piece(c, "Brow", "egg", V(0.21, 0.045, 0.06), at(0, 0.89, -0.12), shade(FUR, 0.2))
	piece(c, "Mouth", "egg", V(0.1, 0.03, 0.03), at(0, 0.74, -0.155), INK)
	piece(c, "Teeth", "block", V(0.07, 0.014, 0.02), at(0, 0.748, -0.162), WHITE)
	for _, side in { -1, 1 } do
		eyeAt(c, V(side * 0.045, 0.855, -0.13), V(0, 0, -1), 0.045, rgb(90, 50, 20))
		piece(c, "Nostril", "ball", V(0.02, 0.015, 0.015), at(side * 0.015, 0.785, -0.16), shade(FACE, 0.5))
		piece(c, "Ear", "egg", V(0.04, 0.1, 0.09), at(side * 0.15, 0.83, 0), FACE)
		bent(c, "Arm", { V(side * 0.11, 0.66, 0), V(side * 0.24, 0.58, -0.02), V(side * 0.3, 0.68, -0.06) }, 0.06, FUR)
		piece(c, "Hand", "ball", V(0.07, 0.07, 0.07), at(side * 0.3, 0.7, -0.06), FACE)
	end
	return V(0, 0.82, -0.13), 0, 0.95
end

-- Lirilì Larilà: an elephant who is mostly cactus, in very big sandals, with a stopwatch.
BODIES.lirili = function(c, _sp, _col, _two)
	local CACT, GREY, SANDAL = rgb(96, 160, 80), rgb(150, 150, 158), rgb(130, 84, 50)
	local RIB = shade(CACT, 0.22)
	for _, side in { -1, 1 } do
		piece(c, "Sandal", "block", V(0.15, 0.03, 0.26), at(side * 0.1, 0.015, -0.03), SANDAL, Enum.Material.Leather)
		piece(c, "Strap", "block", V(0.155, 0.025, 0.03), at(side * 0.1, 0.06, -0.08), SANDAL, Enum.Material.Leather)
		piece(c, "Strap", "block", V(0.155, 0.025, 0.03), at(side * 0.1, 0.06, 0.03), SANDAL, Enum.Material.Leather)
		for k = -1, 1 do
			piece(c, "Toe", "ball", V(0.04, 0.04, 0.04), at(side * 0.1 + k * 0.04, 0.045, -0.13), CACT)
		end
		rod(c, "Leg", V(side * 0.1, 0.22, 0), V(side * 0.1, 0.05, -0.02), 0.1, CACT)
	end
	piece(c, "Cactus", "ball", V(0.34, 0.34, 0.34), at(0, 0.22, 0), CACT)
	piece(c, "Cactus", "cylinder", V(0.4, 0.34, 0.34), upright(0, 0.42, 0), CACT)
	for i = 0, 7 do
		local a = i * math.pi / 4
		piece(c, "Rib", "block", V(0.03, 0.46, 0.03), at(math.sin(a) * 0.163, 0.42, -math.cos(a) * 0.163) * CFrame.Angles(0, -a, 0), RIB)
	end
	for i, a in { 0.4, 1.2, 2.0, 2.8, 3.6, 4.4, 5.2, 6.0 } do
		local y = 0.3 + (i % 3) * 0.12
		piece(c, "Spine", "block", V(0.008, 0.008, 0.05), at(math.sin(a) * 0.18, y, -math.cos(a) * 0.18) * CFrame.Angles(0, -a, 0), rgb(250, 246, 220))
	end
	-- Its arms: a cactus's, one holding the stopwatch it stops time with.
	bent(c, "Arm", { V(-0.16, 0.44, 0), V(-0.3, 0.44, 0), V(-0.3, 0.6, 0) }, 0.1, CACT)
	piece(c, "ArmTop", "ball", V(0.1, 0.1, 0.1), at(-0.3, 0.6, 0), CACT)
	bent(c, "Arm", { V(0.16, 0.36, 0), V(0.28, 0.36, 0), V(0.28, 0.47, -0.02) }, 0.1, CACT)
	piece(c, "Watch", "cylinder", V(0.03, 0.13, 0.13), at(0.28, 0.54, -0.07) * CFrame.Angles(0, math.rad(90), 0), GOLD, Enum.Material.Metal)
	piece(c, "Dial", "cylinder", V(0.005, 0.11, 0.11), at(0.28, 0.54, -0.087) * CFrame.Angles(0, math.rad(90), 0), rgb(250, 246, 236))
	piece(c, "Hand", "block", V(0.006, 0.04, 0.004), at(0.28, 0.555, -0.091), INK)
	piece(c, "Crown", "cylinder", V(0.03, 0.025, 0.025), upright(0.28, 0.615, -0.07), GOLD, Enum.Material.Metal)
	-- The elephant: big ears swept back, a trunk, tusks, calm eyes.
	piece(c, "Head", "egg", V(0.34, 0.3, 0.32), at(0, 0.74, -0.02), GREY)
	for _, side in { -1, 1 } do
		local rot = CFrame.Angles(0, math.rad(-side * 25), 0)
		piece(c, "Ear", "egg", V(0.22, 0.26, 0.04), at(side * 0.24, 0.75, 0.04) * rot, GREY)
		piece(c, "EarIn", "egg", V(0.16, 0.2, 0.02), at(side * 0.235, 0.75, 0.018) * rot, rgb(230, 170, 170))
		rod(c, "Tusk", V(side * 0.06, 0.66, -0.15), V(side * 0.08, 0.6, -0.24), 0.03, rgb(246, 240, 220))
		eyeAt(c, V(side * 0.09, 0.79, -0.15), V(side * 0.25, 0, -1), 0.05, rgb(60, 40, 30), false, GREY)
	end
	local trunk = { V(0, 0.71, -0.16), V(0, 0.6, -0.22), V(0, 0.5, -0.22), V(0, 0.44, -0.26), V(0, 0.45, -0.31) }
	for i = 1, #trunk - 1 do
		rod(c, "Trunk", trunk[i], trunk[i + 1], 0.1 - i * 0.012, GREY)
		if i > 1 then
			piece(c, "Trunk", "ball", V(0.1 - i * 0.012, 0.1 - i * 0.012, 0.1 - i * 0.012), CFrame.new(trunk[i]), GREY)
		end
	end
	return V(0, 0.78, -0.17), 0, 0.9
end

-- Bombombini Gusini: a goose who is also a jet, goggles up.
BODIES.gusini = function(c, _sp, _col, _two)
	local _, P, O = frame(-28)
	local JET, ORANGE = rgb(150, 158, 172), rgb(245, 150, 40)
	for _, side in { -1, 1 } do
		rod(c, "Leg", P(side * 0.07, 0.27, -0.02), P(side * 0.08, 0.04, -0.04), 0.035, ORANGE)
		piece(c, "Foot", "egg", V(0.12, 0.025, 0.14), O(side * 0.08, 0.015, -0.08), ORANGE)
		-- Swept wings, feathered on top; a missile under each.
		local sweep = CFrame.Angles(0, math.rad(-side * 28), 0)
		piece(c, "Wing", "block", V(0.4, 0.03, 0.18), O(side * 0.26, 0.34, 0.14, sweep), JET)
		piece(c, "Feathers", "egg", V(0.32, 0.025, 0.12), O(side * 0.24, 0.36, 0.15, sweep), WHITE)
		rod(c, "Missile", P(side * 0.36, 0.3, 0.02), P(side * 0.36, 0.3, 0.24), 0.04, WHITE)
		piece(c, "Warhead", "ball", V(0.04, 0.04, 0.04), O(side * 0.36, 0.3, 0.01), rgb(220, 50, 50))
		piece(c, "Fin", "wedge", V(0.025, 0.18, 0.16), O(side * 0.07, 0.5, 0.48, CFrame.Angles(0, 0, math.rad(-side * 12))), JET)
		eyeAt(c, P(side * 0.058, 0.785, -0.35), P(side, 0.05, -0.4) - P(0, 0, 0), 0.032)
		local lens = piece(c, "Goggle", "cylinder", V(0.02, 0.05, 0.05), O(side * 0.034, 0.835, -0.38, CFrame.Angles(math.rad(-30), math.rad(90), 0)), rgb(120, 200, 255), Enum.Material.Glass)
		lens.Transparency = 0.15
	end
	piece(c, "Fuselage", "egg", V(0.26, 0.24, 0.92), O(0, 0.36, 0.1), JET)
	piece(c, "Nose", "egg", V(0.16, 0.14, 0.26), O(0, 0.33, -0.34), JET)
	local glass = piece(c, "Cockpit", "egg", V(0.12, 0.08, 0.2), O(0, 0.46, -0.06), rgb(110, 180, 230), Enum.Material.Glass)
	glass.Transparency = 0.2
	piece(c, "Stabiliser", "block", V(0.34, 0.02, 0.1), O(0, 0.38, 0.52), JET)
	rod(c, "Exhaust", P(0, 0.36, 0.54), P(0, 0.36, 0.6), 0.14, rgb(60, 60, 66), Enum.Material.Metal)
	piece(c, "Afterburn", "cylinder", V(0.01, 0.1, 0.1), O(0, 0.36, 0.605, CFrame.Angles(0, math.rad(90), 0)), ORANGE, Enum.Material.Neon)
	bent(c, "Neck", { P(0, 0.4, -0.28), P(0, 0.56, -0.34), P(0, 0.7, -0.3) }, 0.1, WHITE)
	piece(c, "Head", "egg", V(0.14, 0.13, 0.2), O(0, 0.76, -0.32), WHITE)
	piece(c, "Beak", "egg", V(0.07, 0.045, 0.14), O(0, 0.74, -0.44), ORANGE)
	piece(c, "Nail", "ball", V(0.03, 0.025, 0.03), O(0, 0.745, -0.51), rgb(40, 30, 30))
	piece(c, "Strap", "cylinder", V(0.025, 0.15, 0.15), O(0, 0.81, -0.31, CFrame.Angles(0, 0, math.rad(90))), rgb(100, 60, 40), Enum.Material.Leather)
	return P(0, 0.77, -0.4), 0, 0.86
end

-- Brr Brr Patapim: a tree with a monkey's long nose, very big feet, and a hat.
BODIES.patapim = function(c, _sp, _col, _two)
	local BARK, LEAF, FEET = rgb(118, 84, 54), rgb(80, 150, 60), rgb(222, 176, 140)
	for _, side in { -1, 1 } do
		bent(c, "Root", { V(side * 0.08, 0.34, 0), V(side * 0.12, 0.18, -0.01), V(side * 0.13, 0.06, -0.03) }, 0.05, BARK)
		piece(c, "Foot", "egg", V(0.16, 0.07, 0.28), at(side * 0.13, 0.035, -0.07), FEET)
		for k = -1, 1 do
			piece(c, "Toe", "ball", V(0.045, 0.04, 0.045), at(side * 0.13 + k * 0.045, 0.03, -0.2), FEET)
		end
		bent(c, "Branch", { V(side * 0.15, 0.62, 0), V(side * 0.27, 0.7, -0.02), V(side * 0.34, 0.82, -0.02) }, 0.04, BARK)
		rod(c, "Twig", V(side * 0.27, 0.7, -0.02), V(side * 0.37, 0.68, -0.03), 0.025, BARK)
		piece(c, "Leaves", "ball", V(0.08, 0.08, 0.08), at(side * 0.35, 0.85, -0.02), LEAF)
		piece(c, "Leaves", "ball", V(0.06, 0.06, 0.06), at(side * 0.39, 0.68, -0.03), shade(LEAF, 0.1))
		local e = V(side * 0.055, 0.68, -0.16)
		eyeAt(c, e, V(side * 0.15, 0, -1), 0.045, rgb(70, 50, 30))
		browAt(c, e, V(0, 0, -1), 0.05, side * -10, shade(BARK, 0.35))
	end
	piece(c, "Flare", "cylinder", V(0.06, 0.34, 0.34), upright(0, 0.34, 0), BARK, Enum.Material.Wood)
	piece(c, "Trunk", "cylinder", V(0.46, 0.3, 0.3), upright(0, 0.56, 0), BARK, Enum.Material.Wood)
	for i = 0, 5 do
		local a = i * math.pi / 3 + 0.5
		piece(c, "Ridge", "block", V(0.025, 0.44, 0.03), at(math.sin(a) * 0.15, 0.56, -math.cos(a) * 0.15) * CFrame.Angles(0, -a, 0), shade(BARK, 0.3), Enum.Material.Wood)
	end
	piece(c, "Face", "egg", V(0.22, 0.3, 0.05), at(0, 0.62, -0.135), FEET)
	piece(c, "Nose", "egg", V(0.11, 0.2, 0.1), at(0, 0.56, -0.19) * CFrame.Angles(math.rad(-12), 0, 0), rgb(206, 150, 120))
	for _, p in { V(0, 0.86, 0), V(-0.12, 0.82, 0.04), V(0.12, 0.82, 0.04), V(0, 0.84, 0.1) } do
		piece(c, "Leaves", "ball", V(0.22, 0.22, 0.22), CFrame.new(p), if p.X == 0 then LEAF else shade(LEAF, 0.12))
	end
	piece(c, "Brim", "cylinder", V(0.02, 0.26, 0.26), upright(0, 0.97, 0), rgb(50, 70, 40))
	piece(c, "Hat", "cylinder", V(0.1, 0.16, 0.16), upright(0, 1.02, 0), rgb(50, 70, 40))
	piece(c, "HatBand", "cylinder", V(0.02, 0.165, 0.165), upright(0, 0.99, 0), rgb(160, 30, 40))
	return V(0, 0.62, -0.16), 0, 1.07
end

-- Trippi Troppi: a shrimp with a cat's head.
BODIES.trippi = function(c, _sp, _col, _two)
	local _, P, O = frame(-28)
	local SHRIMP, SH2, CAT, CATD, MUZ = rgb(250, 140, 104), rgb(255, 186, 150), rgb(236, 150, 70), rgb(190, 100, 40), rgb(250, 236, 220)
	for i, s in { { 0.0, 0.44, 0.3 }, { 0.13, 0.45, 0.28 }, { 0.25, 0.42, 0.25 }, { 0.35, 0.34, 0.22 }, { 0.42, 0.24, 0.18 }, { 0.46, 0.14, 0.15 } } do
		piece(c, "Shell", "egg", V(s[3] * 0.95, s[3] * 0.9, s[3] * 0.8), O(0, s[2], s[1]), if i % 2 == 0 then SH2 else SHRIMP)
	end
	for k = -1, 1 do
		piece(c, "Tailfan", "egg", V(0.1, 0.03, 0.16), O(k * 0.06, 0.07, 0.56, CFrame.Angles(0, math.rad(k * 25), 0)), SHRIMP)
	end
	for _, side in { -1, 1 } do
		for _, z in { 0.0, 0.12, 0.24 } do
			rod(c, "Leg", P(side * 0.07, 0.34, z), P(side * 0.12, 0.02, z - 0.03), 0.025, SH2)
		end
		rod(c, "Claw", P(side * 0.1, 0.4, -0.1), P(side * 0.16, 0.3, -0.24), 0.03, SHRIMP)
		piece(c, "Pincer", "egg", V(0.05, 0.04, 0.08), O(side * 0.16, 0.3, -0.26), SHRIMP)
		rod(c, "Antenna", P(side * 0.05, 0.74, -0.22), P(side * 0.14, 0.98, -0.42), 0.012, SHRIMP)
		piece(c, "Ear", "wedge", V(0.03, 0.11, 0.1), O(side * 0.1, 0.78, -0.15, CFrame.Angles(0, math.rad(90), 0)), CAT)
		piece(c, "EarIn", "wedge", V(0.02, 0.07, 0.06), O(side * 0.1, 0.77, -0.165, CFrame.Angles(0, math.rad(90), 0)), rgb(250, 190, 200))
		eyeAt(c, P(side * 0.07, 0.65, -0.27), P(side * 0.2, 0, -1) - P(0, 0, 0), 0.06, rgb(120, 190, 80), true)
		for k = -1, 1, 2 do
			piece(c, "Whisker", "block", V(0.14, 0.006, 0.006), O(side * 0.12, 0.575 + k * 0.012, -0.3, CFrame.Angles(0, 0, math.rad(k * 8 * side))), WHITE)
		end
	end
	piece(c, "Head", "egg", V(0.32, 0.28, 0.28), O(0, 0.62, -0.16), CAT)
	for k = -1, 1 do
		piece(c, "Stripe", "block", V(0.02, 0.06, 0.012), O(k * 0.04, 0.72, -0.27), CATD)
	end
	piece(c, "Muzzle", "egg", V(0.14, 0.08, 0.06), O(0, 0.57, -0.29), MUZ)
	piece(c, "Nose", "egg", V(0.035, 0.025, 0.02), O(0, 0.6, -0.315), rgb(240, 120, 140))
	return P(0, 0.64, -0.3), 0, 0.98
end

-- Strawberrelli Flamingelli: a flamingo whose body is a strawberry, on one leg.
BODIES.flamingelli = function(c, _sp, _col, _two)
	local PINK, RED, SEED, LEAF = rgb(250, 130, 160), rgb(225, 40, 60), rgb(250, 220, 110), rgb(70, 150, 60)
	bent(c, "Leg", { V(-0.04, 0.48, 0), V(-0.04, 0.25, 0), V(-0.04, 0.03, 0) }, 0.03, PINK)
	piece(c, "Foot", "egg", V(0.1, 0.02, 0.12), at(-0.04, 0.01, -0.04), PINK)
	bent(c, "Leg", { V(0.05, 0.48, 0), V(0.09, 0.32, -0.06), V(0.05, 0.4, 0.06) }, 0.03, PINK)
	piece(c, "Berry", "egg", V(0.38, 0.32, 0.34), at(0, 0.62, 0), RED)
	piece(c, "Tip", "egg", V(0.22, 0.2, 0.2), at(0, 0.5, 0), RED)
	for _, s in { { -0.1, 0.66 }, { 0.0, 0.7 }, { 0.1, 0.64 }, { -0.05, 0.58 }, { 0.06, 0.56 }, { 0.13, 0.7 }, { -0.13, 0.6 }, { 0.0, 0.52 } } do
		local x, y = s[1], s[2]
		local k = 1 - (x / 0.19) ^ 2 - ((y - 0.62) / 0.16) ^ 2
		local z = if k > 0 then -0.17 * math.sqrt(k) else -0.1
		piece(c, "Seed", "egg", V(0.022, 0.03, 0.012), at(x, y, z), SEED)
	end
	for i = 0, 4 do
		local a = i * math.pi * 2 / 5
		piece(c, "Leaf", "egg", V(0.06, 0.02, 0.16), at(math.sin(a) * 0.08, 0.77, -math.cos(a) * 0.08) * CFrame.Angles(0, -a, 0) * CFrame.Angles(math.rad(-20), 0, 0), LEAF)
	end
	for _, side in { -1, 1 } do
		piece(c, "Wing", "egg", V(0.06, 0.18, 0.24), at(side * 0.2, 0.64, 0.04) * CFrame.Angles(0, 0, math.rad(side * 10)), PINK)
		eyeAt(c, V(side * 0.042, 1.025, -0.11), V(side, 0.1, -0.6), 0.028, rgb(250, 210, 60))
	end
	bent(c, "Neck", { V(0, 0.78, 0.02), V(0, 0.88, 0.06), V(0, 0.97, 0.02), V(0, 1.0, -0.06) }, 0.05, PINK)
	piece(c, "Head", "egg", V(0.11, 0.1, 0.14), at(0, 1.01, -0.09), PINK)
	rod(c, "Beak", V(0, 1.0, -0.15), V(0, 0.95, -0.22), 0.04, rgb(250, 240, 240))
	rod(c, "BeakTip", V(0, 0.95, -0.22), V(0, 0.92, -0.24), 0.035, INK)
	return V(0, 1.0, -0.14), 0, 1.06
end

-- Blueberrinni Octopusini: a blueberry with an octopus's eight arms.
BODIES.octopusini = function(c, _sp, _col, _two)
	local BERRY, TENT = rgb(64, 74, 150), rgb(100, 90, 180)
	piece(c, "Berry", "ball", V(0.56, 0.56, 0.56), at(0, 0.48, 0), BERRY)
	piece(c, "Bloom", "egg", V(0.4, 0.2, 0.1), at(0.04, 0.64, -0.2) * CFrame.Angles(math.rad(-40), 0, 0), light(BERRY, 0.18)).Transparency = 0.4
	piece(c, "Crown", "cylinder", V(0.02, 0.1, 0.1), upright(0, 0.76, 0), rgb(40, 40, 80))
	for i = 0, 4 do
		local a = i * math.pi * 2 / 5
		piece(c, "Sepal", "egg", V(0.04, 0.02, 0.1), at(math.sin(a) * 0.06, 0.765, -math.cos(a) * 0.06) * CFrame.Angles(0, -a, 0), rgb(40, 44, 90))
	end
	for _, side in { -1, 1 } do
		eyeAt(c, V(side * 0.1, 0.52, -0.245), V(side * 0.1, 0, -1), 0.12, rgb(60, 160, 220))
		piece(c, "Blush", "egg", V(0.06, 0.03, 0.02), at(side * 0.16, 0.44, -0.24), rgb(255, 140, 170), Enum.Material.Neon).Transparency = 0.5
	end
	piece(c, "Mouth", "egg", V(0.05, 0.04, 0.02), at(0, 0.41, -0.27), INK)
	for i = 0, 7 do
		local a = i * math.pi / 4 + math.pi / 8
		local d = V(math.sin(a), 0, -math.cos(a))
		local pts = { d * 0.14 + V(0, 0.26, 0), d * 0.26 + V(0, 0.12, 0), d * 0.38 + V(0, 0.06, 0), d * 0.46 + V(0, 0.1, 0) }
		for k = 1, 3 do
			rod(c, "Tentacle", pts[k], pts[k + 1], 0.1 - k * 0.018, TENT)
		end
		piece(c, "Tentacle", "ball", V(0.082, 0.082, 0.082), CFrame.new(pts[2]), TENT)
		piece(c, "Tentacle", "ball", V(0.064, 0.064, 0.064), CFrame.new(pts[3]), TENT)
	end
	return V(0, 0.5, -0.27), 0, 0.78
end

-- Girafa Celeste: a giraffe with a watermelon's body, in a space helmet.
BODIES.girafa = function(c, _sp, _col, _two)
	local MELON, STRIPE, TAN, SPOT = rgb(70, 150, 70), rgb(30, 90, 40), rgb(236, 190, 110), rgb(160, 100, 50)
	for _, x in { -0.11, 0.11 } do
		for _, z in { -0.1, 0.14 } do
			rod(c, "Leg", V(x, 0.36, z), V(x, 0.04, z), 0.05, TAN)
			piece(c, "Hoof", "cylinder", V(0.04, 0.055, 0.055), upright(x, 0.02, z), rgb(60, 40, 30))
		end
	end
	piece(c, "Melon", "egg", V(0.42, 0.34, 0.5), at(0, 0.46, 0.02), MELON)
	for k = -3, 3 do
		local b = math.rad(k * 24)
		piece(c, "Stripe", "egg", V(0.03, 0.02, 0.46), at(math.sin(b) * 0.2, 0.46 + math.cos(b) * 0.162, 0.02) * CFrame.Angles(0, 0, -b), STRIPE)
	end
	rod(c, "Neck", V(0, 0.56, -0.16), V(0, 0.86, -0.2), 0.09, TAN)
	for i = 0, 3 do
		piece(c, "Spot", "egg", V(0.045, 0.05, 0.02), at((i % 2 - 0.5) * 0.03, 0.62 + i * 0.06, -0.21 - i * 0.004), SPOT)
	end
	piece(c, "Head", "egg", V(0.13, 0.13, 0.22), at(0, 0.9, -0.24), TAN)
	piece(c, "Muzzle", "egg", V(0.1, 0.08, 0.1), at(0, 0.88, -0.33), light(TAN, 0.3))
	for _, side in { -1, 1 } do
		rod(c, "Ossicone", V(side * 0.03, 0.95, -0.2), V(side * 0.035, 1.0, -0.2), 0.02, TAN)
		piece(c, "Knob", "ball", V(0.03, 0.03, 0.03), at(side * 0.035, 1.005, -0.2), SPOT)
		piece(c, "Ear", "egg", V(0.08, 0.03, 0.04), at(side * 0.08, 0.94, -0.2) * CFrame.Angles(0, 0, math.rad(side * -20)), TAN)
		eyeAt(c, V(side * 0.05, 0.92, -0.3), V(side * 0.6, 0, -1), 0.035, rgb(60, 40, 20))
	end
	local helmet = piece(c, "Helmet", "ball", V(0.29, 0.29, 0.29), at(0, 0.92, -0.25), rgb(200, 230, 255), Enum.Material.Glass)
	helmet.Transparency = 0.65
	piece(c, "Collar", "cylinder", V(0.04, 0.18, 0.18), upright(0, 0.79, -0.21), rgb(230, 230, 236), Enum.Material.Metal)
	piece(c, "Pack", "block", V(0.16, 0.12, 0.1), at(0, 0.66, 0.14), rgb(236, 236, 240))
	rod(c, "Tail", V(0, 0.5, 0.27), V(0, 0.36, 0.32), 0.02, TAN)
	piece(c, "Tuft", "ball", V(0.04, 0.04, 0.04), at(0, 0.35, 0.32), SPOT)
	return V(0, 0.92, -0.32), 0, 1.07
end

-- La Vaca Saturno Saturnita: a cow's head on Saturn, walking on two feet.
BODIES.saturnita = function(c, _sp, _col, _two)
	local PLANET, BAND1, BAND2 = rgb(226, 184, 120), rgb(200, 150, 90), rgb(240, 214, 160)
	for _, side in { -1, 1 } do
		bent(c, "Leg", { V(side * 0.08, 0.3, 0), V(side * 0.09, 0.15, -0.01), V(side * 0.09, 0.04, -0.02) }, 0.06, SKIN)
		piece(c, "Foot", "egg", V(0.09, 0.04, 0.15), at(side * 0.09, 0.02, -0.05), SKIN)
	end
	piece(c, "Planet", "ball", V(0.52, 0.52, 0.52), at(0, 0.5, 0), PLANET)
	for i, y in { 0.42, 0.58, 0.66 } do
		local d = 2 * math.sqrt(0.26 ^ 2 - (y - 0.5) ^ 2) + 0.006
		piece(c, "Band", "cylinder", V(0.04, d, d), upright(0, y, 0), if i == 2 then BAND2 else BAND1)
	end
	local tilt = CFrame.Angles(math.rad(-12), 0, math.rad(8)) * CFrame.Angles(0, 0, math.rad(90))
	piece(c, "Ring", "cylinder", V(0.015, 0.92, 0.92), CFrame.new(0, 0.5, 0) * tilt, rgb(236, 218, 170))
	piece(c, "Ring", "cylinder", V(0.018, 0.72, 0.72), CFrame.new(0, 0.5, 0) * tilt, rgb(190, 160, 110))
	piece(c, "Head", "egg", V(0.3, 0.26, 0.28), at(0, 0.86, -0.02), WHITE)
	piece(c, "Patch", "egg", V(0.1, 0.08, 0.03), at(0.08, 0.92, -0.115), INK)
	piece(c, "Patch", "egg", V(0.12, 0.1, 0.03), at(-0.1, 0.84, 0.1), INK)
	piece(c, "Muzzle", "egg", V(0.2, 0.11, 0.12), at(0, 0.79, -0.13), rgb(246, 180, 180))
	for _, side in { -1, 1 } do
		piece(c, "Nostril", "egg", V(0.03, 0.02, 0.01), at(side * 0.04, 0.795, -0.19), rgb(150, 80, 90))
		eyeAt(c, V(side * 0.07, 0.89, -0.135), V(side * 0.2, 0, -1), 0.06, rgb(40, 30, 30))
		rod(c, "Horn", V(side * 0.08, 0.96, -0.02), V(side * 0.15, 1.03, -0.02), 0.035, rgb(240, 230, 200))
		piece(c, "Ear", "egg", V(0.12, 0.05, 0.07), at(side * 0.18, 0.9, 0) * CFrame.Angles(0, 0, math.rad(side * -20)), WHITE)
		piece(c, "EarIn", "egg", V(0.08, 0.02, 0.04), at(side * 0.18, 0.9, -0.025) * CFrame.Angles(0, 0, math.rad(side * -20)), rgb(246, 180, 180))
	end
	for _, p in { V(-0.46, 0.62, -0.1), V(0.44, 0.38, -0.12), V(0.3, 0.74, -0.2) } do
		piece(c, "Star", "ball", V(0.03, 0.03, 0.03), CFrame.new(p), rgb(255, 240, 190), Enum.Material.Neon)
	end
	return V(0, 0.88, -0.15), 0, 1.04
end

-- Which body each real brainrot is built as (Roster: on while Roster.REAL is).
BrainrotFigure.RealSpecs = {
	unicornetto = { body = "tralalero" },
	coccodrillo = { body = "bombardiro" },
	reginaBallo = { body = "ballerina" },
	espressivo = { body = "assassino" },
	bananino = { body = "chimpanzini" },
	croissantino = { body = "lirili" },
	pigeonetto = { body = "gusini" },
	spaghettone = { body = "patapim" },
	gattinoGalattico = { body = "trippi" },
	fenicottero = { body = "flamingelli" },
	polpoPostino = { body = "octopusini" },
	giraffa = { body = "girafa" },
	moonCheese = { body = "saturnita" },
} :: { [string]: Spec }

---------------------------------------------------------------------------------------------------
-- Building one
---------------------------------------------------------------------------------------------------
-- The figure's root: the invisible part at its feet, anchored, its PrimaryPart.
local function rootFor(model: Model): BasePart
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.CastShadow = false
	root.Transparency = 1
	root.Size = Vector3.new(0.2, 0.2, 0.2)
	root.CFrame = CFrame.new()
	root.Parent = model
	model.PrimaryPart = root
	return root
end

-- (Build 146) An artist's model of the brainrot, when the owner has put one in the place: a Model
-- named by the brainrot's id in ReplicatedStorage.BrainrotModels, facing -Z, any size (a mesh from
-- a modeller or the Creator Store). It's used instead of the part-built figure everywhere a
-- brainrot stands or turns: grown or shrunk to `height`, stood on its feet at the origin, its
-- joints taken out and every part welded to a root, as a built one is. Nil when there's none.
function BrainrotFigure.fromStore(id: string, height: number, tint: Color3?): Model?
	local okStore, store = pcall(function()
		return game:GetService("ReplicatedStorage"):FindFirstChild("BrainrotModels")
	end)
	if not okStore or not store then
		return nil
	end
	local src = store:FindFirstChild(id)
	if not src or not src:IsA("Model") then
		return nil
	end
	local model = src:Clone()
	local parts: { BasePart } = {}
	local lo: Vector3?, hi: Vector3?
	for _, d in model:GetDescendants() do
		if d:IsA("JointInstance") or d:IsA("WeldConstraint") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			table.insert(parts, d)
			local h = d.Size / 2
			for _, sx in { -1, 1 } do
				for _, sy in { -1, 1 } do
					for _, sz in { -1, 1 } do
						local p = d.CFrame * Vector3.new(sx * h.X, sy * h.Y, sz * h.Z)
						lo = if lo then Vector3.new(math.min(lo.X, p.X), math.min(lo.Y, p.Y), math.min(lo.Z, p.Z)) else p
						hi = if hi then Vector3.new(math.max(hi.X, p.X), math.max(hi.Y, p.Y), math.max(hi.Z, p.Z)) else p
					end
				end
			end
		end
	end
	if #parts == 0 or not lo or not hi then
		model:Destroy()
		return nil
	end
	local k = height / math.max(hi.Y - lo.Y, 0.01)
	local base = Vector3.new((lo.X + hi.X) / 2, lo.Y, (lo.Z + hi.Z) / 2)
	model.Name = "BrainrotFigure"
	local root = rootFor(model)
	local c: Ctx = { model = model, root = root, s = 1, flex = false }
	for _, p in parts do
		local rel = p.CFrame.Position - base
		p.Size = p.Size * k
		p.CFrame = CFrame.new(rel * k) * p.CFrame.Rotation
		for _, m in p:GetChildren() do
			if m:IsA("SpecialMesh") then
				m.Scale = m.Scale * k
				m.Offset = m.Offset * k
			end
		end
		if tint then
			p.Color = p.Color:Lerp(tint, 0.35)
		end
		weld(c, p)
	end
	model:SetAttribute("Brainrot", id)
	model:SetAttribute("Height", height)
	model:SetAttribute("Artist", true)
	return model
end

-- Builds the brainrot `id` (a meme curio), `height` studs tall. `colour`: its curio's colour (or
-- its mutation's, which tints it). Nil if it has no figure (a curio that isn't a brainrot).
-- (Build 146) An artist's model in the place wins (fromStore); a real brainrot (shared/Roster) is
-- built to its own shape (RealSpecs); every other one is the Maison's own design.
function BrainrotFigure.build(id: string, height: number, colour: Color3?, tint: Color3?): Model?
	local stored = BrainrotFigure.fromStore(id, height, tint)
	if stored then
		return stored
	end
	local real = if Roster.real(id) then BrainrotFigure.RealSpecs[id] else nil
	local sp = real or BrainrotFigure.Specs[id]
	if not sp then
		return nil
	end
	local body = BODIES[sp.body]
	if not body then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = "BrainrotFigure"
	local root = rootFor(model)
	local wear: { string } = sp.wear or {}
	local c: Ctx = { model = model, root = root, s = height, flex = table.find(wear, "flex") ~= nil }
	local col = sp.colour or colour or rgb(220, 180, 110)
	if tint then
		col = col:Lerp(tint, 0.45)
	end
	local two = sp.second or shade(col, 0.35)
	-- (Build 146) Its limbs in its own colour, a shade down; its eyes a warm brown, or its own.
	c.tone = sp.limbs or shade(col, 0.3)
	c.iris = sp.iris
	local fc, r, top = body(c, sp, col, two)
	if real then
		-- (A real one has its own face, in its own colours: a mutation tints all but its eyes.)
		if tint then
			for _, d in model:GetDescendants() do
				if d:IsA("BasePart") and d ~= root and d.Name ~= "Eye" and d.Name ~= "Iris" and d.Name ~= "Pupil" and d.Name ~= "Glint" then
					d.Color = d.Color:Lerp(tint, 0.4)
				end
			end
		end
	elseif sp.body ~= "queen" then
		face(c, fc, r, sp.mood or "happy", sp.feature ~= nil and sp.feature.bigEyes == true, sp.feature ~= nil and sp.feature.beak == true, col)
	else
		face(c, fc, r, sp.mood or "proud", nil, nil, two)
	end
	for _, w in wear do
		local f = WEAR[w]
		if f then
			pcall(f, c, fc, r, top, col, two)
		end
	end
	model:SetAttribute("Brainrot", id)
	model:SetAttribute("Height", height)
	return model
end

-- Stands a figure just built (at the origin) at `cf`: every part of it moved there at once (so it
-- needs no physics to follow its root, as in a model that's never simulated).
function BrainrotFigure.place(model: Model, cf: CFrame)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CFrame = cf * d.CFrame
		end
	end
end

return BrainrotFigure
