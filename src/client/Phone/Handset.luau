--!strict
-- The While You Wait phone: something to do until the next round. It slides up over the game with one of your
-- pets on its first page and four things to open, and puts itself away the moment there's a round to play.
-- Nothing on it is paid for, and nothing on it pays: it's for fun, and it keeps your best.

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Sounds = require(script.Parent.Parent.Fx.Sounds)
local Hud = require(script.Parent.Parent.UI.Hud)
local Look = require(script.Parent.Parent.UI.Look)
local Menus = require(script.Parent.Parent.UI.Menus)
local Cuddle = require(script.Parent.Cuddle)
local Dunks = require(script.Parent.Dunks)
local Flaps = require(script.Parent.Flaps)
local Gram = require(script.Parent.Gram)
local Clips = require(script.Parent.Clips)
local Fur = require(script.Parent.Fur)
local Host = require(script.Parent.Host)
local Set = require(script.Parent.Set)
local Skin = require(script.Parent.Skin)

local player = Players.LocalPlayer
local Handset = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local GO = 0.3 -- seconds to slide up
local BAR = 46 -- the top of its screen, which the apps leave alone
local BEZEL = 10

-- Set by Controllers/Home.
Handset.ask = function(_what: string, _about: any) end
Handset.save = function(): any
	return nil
end
Handset.calm = function(): boolean
	return false
end
Handset.onOpen = function() end

local APPS: { { name: string, app: Host.App, colour: Color3, best: string? } } = {
	{ name = "Pet Flaps", app = Flaps, colour = rgb(64, 146, 220), best = "flaps" },
	{ name = "Pet Dunks", app = Dunks, colour = rgb(228, 122, 50), best = "dunks" },
	{ name = "Petstagram", app = Gram :: any, colour = rgb(112, 84, 214) },
	{ name = "Cuddle", app = Cuddle :: any, colour = rgb(240, 74, 104) },
}

local gui: ScreenGui? = nil
local stage: GuiBase2d? = nil
local room = Vector2.new(1280, 662)
local touch, small = false, false
local size = Vector2.zero -- of its screen
local parts: { [string]: any } = {}
local on, age = false, 9 -- up (or on its way), and since when
local current: { name: string, app: Host.App, page: Frame, host: Host.Host }? = nil
local wall: { page: Frame, set: Set.Scene, pet: Set.Puppet, mine: Host.Mine, coat: { Fur.Hair }, growing: thread? }? = nil
local chosen: Host.Mine? = nil
local bests: { [string]: number } = {} -- as this device knows them: the server's catch up
local bound = false
local spot = Vector3.zero -- where the pet stands on the first page
local wiggle = 0
local shown = 0 -- how long the button's been there, this wait
local known = false -- they've had it out: they know what it is
local said = ""

-- Whose it is ------------------------------------------------------------------------------------------

local FINISH: { [string]: number } = { Gold = 1, Starlit = 2 }
local LENT: Host.Mine = { id = "pup", finish = nil, uid = 0, level = 1 }
local listed: { of: any, count: number, list: { Host.Mine } }? = nil
-- One of each sort, the finest first.
local function mine(): { Host.Mine }
	local save = Handset.save()
	local pets = if type(save) == "table" then save.pets else nil
	if type(pets) ~= "table" or #pets == 0 then
		return { LENT }
	end
	if listed and listed.of == pets and listed.count == #pets then
		return listed.list
	end
	local seen: { [string]: Host.Mine }, list: { Host.Mine } = {}, {}
	for _, p in pets do
		if Pets.byId[p.id] then
			local coat = Pets.bare(Pets.coat(p)) -- (in the phone they're all one size)
			local key = p.id .. (coat or "")
			local had = seen[key]
			if not had then
				local one: Host.Mine = { id = p.id, finish = coat, uid = p.uid, level = p.level or 1 }
				seen[key] = one
				table.insert(list, one)
			elseif (p.level or 1) > had.level then
				had.uid, had.level = p.uid, p.level
			end
		end
	end
	local function worth(one: Host.Mine): number
		local rarity = Config.Rarities[Pets.byId[one.id].rarity]
		return (if rarity then rarity.order else 0) * 10 + (if one.finish then FINISH[(Pets.split(one.finish)) or ""] or 1 else 0)
	end
	table.sort(list, function(a, b)
		local x, y = worth(a), worth(b)
		return if x ~= y then x > y else a.id < b.id
	end)
	if #list == 0 then
		list = { LENT }
	end
	listed = { of = pets, count = #pets, list = list }
	return list
end
-- The one they last played with; or whoever walks with them.
local function favourite(): Host.Mine
	local list = mine()
	local c = chosen
	if c then
		for _, one in list do
			if one.id == c.id and one.finish == c.finish then
				return one
			end
		end
	end
	local save = Handset.save()
	if type(save) == "table" and type(save.pets) == "table" and (save.buddy or 0) > 0 then
		for _, p in save.pets do
			if p.uid == save.buddy then
				for _, one in list do
					if one.id == p.id and one.finish == Pets.bare(Pets.coat(p)) then
						return one
					end
				end
			end
		end
	end
	return list[1]
end
local function skin(): Color3
	local character = player.Character
	if character then
		for _, name in { "RightHand", "RightLowerArm", "Right Arm" } do
			local p = character:FindFirstChild(name)
			if p and p:IsA("BasePart") then
				return p.Color
			end
		end
	end
	return rgb(234, 184, 146)
end
local function best(what: string): number
	local save = Handset.save()
	local kept = if type(save) == "table" and type(save.phone) == "table" then tonumber(save.phone[what]) else nil
	return math.max(kept or 0, bests[what] or 0)
end
-- Who else in this server has the best at it.
local function rival(what: string): (string?, number)
	local who, most = nil :: string?, 0
	for _, p in Players:GetPlayers() do
		local n = p:GetAttribute("Best_" .. what)
		if p ~= player and type(n) == "number" and n > most then
			who, most = p.DisplayName, n
		end
	end
	return who, most
end

local function lend(page: Frame): Host.Host
	return {
		screen = page,
		size = size,
		wide = small,
		touch = touch,
		skin = skin(),
		calm = Handset.calm,
		pets = mine,
		pet = favourite,
		choose = function(one: Host.Mine)
			chosen = one
		end,
		pic = function(parent: Instance, id: string, finish: string?): GuiObject
			return Menus.pet(parent, id, false, finish) :: any
		end,
		icon = function(parent: Instance, name: string)
			Hud.icon(parent, name)
		end,
		best = best,
		rival = rival,
		begin = function(what: string)
			Handset.ask("phone", { begin = what })
		end,
		score = function(what: string, n: number): boolean
			if what == "cuddles" then
				bests[what] = best(what) + n
				Handset.ask("phone", { what = what, n = n })
				return true
			end
			local new = n > best(what)
			if new then
				bests[what] = n
				Handset.ask("phone", { what = what, n = n })
			end
			return new
		end,
		sound = function(name: string, how: any?)
			Sounds.play(name, how)
		end,
		loop = function(name: string, parent: Instance): Sound
			return Sounds.loop(name, parent)
		end,
	}
end

-- What it looks like -----------------------------------------------------------------------------------

-- The picture on the button that opens it: a little phone, lit, with a paw on it.
function Handset.glyph(parent: Instance, high: number)
	local body = Look.box(parent, "Glyph", UDim2.fromOffset(high * 0.58, high), UDim2.fromScale(0.5, 0.5), Skin.BLACK)
	body.AnchorPoint = Vector2.new(0.5, 0.5)
	body.Rotation = 9
	Look.round(body, math.floor(high * 0.13))
	Look.edge(body, Look.WHITE, math.max(1.5, high * 0.045))
	local lit = Look.box(body, "Lit", UDim2.new(1, -high * 0.12, 1, -high * 0.2), UDim2.fromScale(0.5, 0.5), Look.WHITE)
	lit.AnchorPoint = Vector2.new(0.5, 0.5)
	Look.round(lit, math.floor(high * 0.07))
	Look.shade(lit, rgb(104, 98, 138), rgb(246, 190, 146))
	local paw = Look.box(lit, "IconBox", UDim2.fromOffset(high * 0.44, high * 0.44), UDim2.fromScale(0.5, 0.5))
	paw.AnchorPoint = Vector2.new(0.5, 0.5)
	Hud.icon(paw, "Paw")
end

-- What's on each app's tile.
local DRAW: { [string]: (f: Frame, w: number) -> () } = {}
local function face(f: Frame, id: string, w: number, x: number, y: number)
	local box = Look.box(f, "PetBox", UDim2.fromOffset(w, w), UDim2.fromScale(x, y))
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.ZIndex = 3
	Menus.pet(box, id)
end
DRAW["Pet Flaps"] = function(f, w)
	face(f, "duck", w * 0.8, 0.5, 0.52)
end
DRAW["Pet Dunks"] = function(f, w)
	-- (The ball: its seams.)
	local ball = Look.box(f, "Ball", UDim2.fromOffset(w * 0.68, w * 0.68), UDim2.fromScale(0.5, 0.5), rgb(255, 178, 96))
	ball.AnchorPoint = Vector2.new(0.5, 0.5)
	ball.ClipsDescendants = true
	Look.round(ball, -1)
	local seam, thick = rgb(108, 50, 22), math.max(1.5, w * 0.035)
	for _, one in { { thick, w * 0.68 }, { w * 0.68, thick } } do
		local line = Look.box(ball, "Seam", UDim2.fromOffset(one[1], one[2]), UDim2.fromScale(0.5, 0.5), seam)
		line.AnchorPoint = Vector2.new(0.5, 0.5)
	end
	for _, side in { -1, 1 } do
		-- (A curve each side of the middle: short pieces of it, as nothing can be cut to a round.)
		for k = -3, 3 do
			local a = k / 3 * 0.72
			local piece = Look.box(ball, "Seam", UDim2.fromOffset(thick, w * 0.12), UDim2.fromScale(0.5 + side * (0.62 - math.cos(a) * 0.42), 0.5 + math.sin(a) * 0.56), seam)
			piece.AnchorPoint = Vector2.new(0.5, 0.5)
			piece.Rotation = side * math.deg(a) * 0.8
			Look.round(piece, -1)
		end
	end
end
DRAW.Petstagram = function(f, w)
	-- (A camera, with a paw for a lens.)
	local body = Look.box(f, "Camera", UDim2.fromScale(0.66, 0.5), UDim2.fromScale(0.5, 0.54), Skin.WHITE)
	body.AnchorPoint = Vector2.new(0.5, 0.5)
	Look.round(body, math.floor(w * 0.12))
	local bump = Look.box(f, "Bump", UDim2.fromScale(0.24, 0.14), UDim2.fromScale(0.5, 0.275), Skin.WHITE)
	bump.AnchorPoint = Vector2.new(0.5, 0.5)
	Look.round(bump, math.floor(w * 0.045))
	local lens = Look.box(body, "Lens", UDim2.fromOffset(w * 0.4, w * 0.4), UDim2.fromScale(0.5, 0.5), rgb(112, 84, 214))
	lens.AnchorPoint = Vector2.new(0.5, 0.5)
	Look.round(lens, -1)
	local paw = Look.box(lens, "IconBox", UDim2.fromScale(0.84, 0.84), UDim2.fromScale(0.5, 0.5))
	paw.AnchorPoint = Vector2.new(0.5, 0.5)
	Hud.icon(paw, "Paw")
end
DRAW.Cuddle = function(f, w)
	local h = Look.heart(f, "Heart", w * 0.64, Skin.WHITE)
	h.Position = UDim2.fromScale(0.5, 0.53)
end

local function release()
	if bound then
		bound = false
		ContextActionService:UnbindAction("PhonePlay")
	end
end
-- (Space plays the game on the phone, rather than making them jump: only while there's one to play.)
local function take()
	if bound or touch then
		return
	end
	bound = true
	ContextActionService:BindActionAtPriority("PhonePlay", function(_: string, state: Enum.UserInputState, _: InputObject): Enum.ContextActionResult?
		local c = current
		if not on or not c or not c.app.key or UserInputService:GetFocusedTextBox() then
			return Enum.ContextActionResult.Pass
		end
		if state == Enum.UserInputState.Begin then
			c.app.key()
		end
		return Enum.ContextActionResult.Sink
	end, false, 3000, Enum.KeyCode.Space, Enum.KeyCode.Up, Enum.KeyCode.ButtonA)
end

local function unwall()
	if wall then
		wall.page:Destroy()
		wall = nil
	end
end
local function quit()
	local c = current
	if c then
		current = nil
		c.app.close()
		c.page:Destroy()
	end
	release()
end

local open: (name: string) -> ()
-- The photo behind the first page.
local function photo(page: Frame, one: Host.Mine)
	local back = Look.box(page, "Photo", UDim2.fromScale(1, 1), nil, Look.WHITE)
	local s = Clips.stage(back, Clips.DUSK, Clips.GRASS, size.Y, size.X / size.Y, touch, 5)
	Clips.lens(back)
	s.camera.FieldOfView = 24
	local high = if small then 4.6 else 7.4
	local far = Set.back(high, 24)
	spot = if small then V(-0.27 * high * size.X / size.Y, 0, 0) else Vector3.zero
	s.camera.CFrame = CFrame.lookAt(V(0, if small then 2.2 else 2.5, far), V(0, if small then 1.85 else 2.35, 0))
	local m = Set.measure(one.id)
	local tall = 3.1 / math.max(m.top, m.across * 1.7)
	local pet = Set.pet(s.world, one.id, one.finish, tall)
	Set.pose(pet, CF(), 0, 0)
	local coat: { Fur.Hair } = {}
	local growing = coroutine.create(function()
		Fur.grow(pet.view.model, pet, Fur.coat(pet), one.id, if touch then 150 else 260, tall, coroutine.yield, coat)
	end)
	coroutine.resume(growing)
	wall = { page = back, set = s, pet = pet, mine = one, coat = coat, growing = growing }
end
-- Its first page: the clock, one of their pets on a hill, and what there is to do.
local function front()
	quit()
	local one, kept = favourite(), wall
	if kept and (kept.mine.id ~= one.id or kept.mine.finish ~= one.finish) then
		unwall()
		kept = nil
	end
	if kept then
		kept.page.Parent = nil
	end
	local screen = parts.screen :: Frame
	local old = screen:FindFirstChild("Front")
	if old then
		old:Destroy()
	end
	local page = Look.box(screen, "Front", UDim2.fromScale(1, 1), nil, Look.WHITE)
	page.ClipsDescendants = true
	parts.front, parts.back.Visible = page, false
	-- Behind it all, a photo of one of theirs, out in the grass at the end of the day. (On its side, the pet
	-- has the left of it to itself. It's the same one all the while the phone's up: only put away for an app.)
	local w = math.floor(size.X * 0.46)
	if kept then
		kept.page.Parent = page
	else
		photo(page, one)
	end

	local left = if small then w else 0
	local across = size.X - left
	parts.clock = Skin.text(page, "Clock", if small then 46 else 76, "SemiBold")
	parts.clock.Position = UDim2.fromOffset(left, if small then 44 else 50)
	parts.clock.Size = UDim2.fromOffset(across, if small then 50 else 80)
	parts.clock.ZIndex = 4
	Skin.over(parts.clock)
	parts.until_ = Skin.text(page, "Until", if small then 15 else 17, "Bold")
	parts.until_.Position = UDim2.fromOffset(left, if small then 92 else 126)
	parts.until_.Size = UDim2.fromOffset(across, 24)
	parts.until_.ZIndex = 4
	Skin.over(parts.until_, 1.5)

	-- What there is to do, across the foot of it.
	local tile = 62
	local cell = (across - 28) / #APPS
	local top = if small then 146 else size.Y - tile - 72
	local tray = Look.box(page, "Tray", UDim2.fromOffset(across - 20, tile + (if small then 58 else 60)), UDim2.fromOffset(left + 10, top - 12), Skin.BLACK, 0.52)
	tray.ZIndex = 3
	Look.round(tray, 26)
	for k, a in APPS do
		local x, y = left + 14 + (k - 0.5) * cell, top
		local b = Instance.new("TextButton")
		b.Name = a.name
		b.Text = ""
		b.AutoButtonColor = true
		b.BorderSizePixel = 0
		b.BackgroundColor3 = Look.WHITE
		b.Size = UDim2.fromOffset(tile, tile)
		b.AnchorPoint = Vector2.new(0.5, 0)
		b.Position = UDim2.fromOffset(x, y)
		b.ZIndex = 4
		b.Parent = page
		Look.round(b, 15)
		Look.shade(b, Palette.shade(a.colour, 0.14), Palette.shade(a.colour, -0.1))
		b.Activated:Connect(function()
			Look.sound("click")
			open(a.name)
		end)
		local art = Look.box(b, "Art", UDim2.fromScale(1, 1))
		art.ClipsDescendants = true
		DRAW[a.name](art, tile)
		local t = Skin.text(page, "Name" .. k, 13, "Bold")
		t.Text = a.name
		t.Position = UDim2.fromOffset(x - cell / 2, y + tile + 4)
		t.Size = UDim2.fromOffset(cell, 18)
		t.ZIndex = 4
		local n = if a.best then best(a.best) else if a.name == "Cuddle" then best("cuddles") else 0
		if n > 0 then
			local score = Skin.text(page, "Best" .. k, 12, "SemiBold", rgb(206, 206, 214))
			score.Text = if a.best then "Best " .. n else n .. (if n == 1 then " cuddle" else " cuddles")
			score.Position = UDim2.fromOffset(x - cell / 2, y + tile + 20)
			score.Size = UDim2.fromOffset(cell, 17)
			score.ZIndex = 4
		end
	end
end

function open(name: string)
	for _, a in APPS do
		if a.name == name then
			quit()
			if wall then
				wall.page.Parent = nil
			end
			if parts.front then
				parts.front:Destroy()
				parts.front, parts.clock, parts.until_ = nil, nil, nil
			end
			local page = Look.box(parts.screen, "Page", UDim2.fromScale(1, 1), nil, Skin.BLACK)
			page.ClipsDescendants = true
			local host = lend(page)
			current = { name = name, app = a.app, page = page, host = host }
			a.app.open(host)
			parts.back.Visible = true
			if a.app.key then
				take()
			end
		end
	end
end

local function clock(left: number): string
	local s = math.max(0, math.ceil(left))
	return string.format("%d:%02d", s // 60, s % 60)
end

-- Up and down ------------------------------------------------------------------------------------------

local function build()
	local g = stage :: GuiBase2d
	small = math.min(room.X, room.Y) < 500
	local high = if small then room.Y - 58 - 6 else math.min(640, room.Y - 58 - 24)
	local wide = if small then math.min(660, room.X - 24) else 370
	size = Vector2.new(wide - BEZEL * 2, high - BEZEL * 2)
	local body = Instance.new("TextButton") -- (so a press on it doesn't go through to the game)
	body.Name = "Phone"
	body.Text = ""
	body.AutoButtonColor = false
	body.BorderSizePixel = 0
	body.BackgroundColor3 = Skin.BLACK
	body.Size = UDim2.fromOffset(wide, high)
	body.AnchorPoint = Vector2.new(if small then 0.5 else 1, 0.5)
	body.Visible = false
	body.Parent = g
	Look.round(body, 42)
	Look.edge(body, rgb(98, 100, 110), 2.5)
	parts.body = body
	-- (The buttons down its side, or along the top of it if that's how it's held.)
	for _, one in { { 0.2, 26, -1 }, { 0.29, 46, -1 }, { 0.39, 46, -1 }, { 0.3, 72, 1 } } do
		local long, near = one[2], one[3] < 0
		local knob = Look.box(body, "Knob", if small then UDim2.fromOffset(long, 5) else UDim2.fromOffset(5, long), if small then UDim2.new(one[1], 0, if near then 1 else 0, if near then 1 else -6) else UDim2.new(if near then 0 else 1, if near then -6 else 1, one[1], 0), rgb(74, 76, 84))
		knob.ZIndex = 0
		Look.round(knob, 2)
	end
	local screen = Look.box(body, "Screen", UDim2.fromOffset(size.X, size.Y), UDim2.fromOffset(BEZEL, BEZEL), Skin.BLACK)
	screen.ClipsDescendants = true
	parts.screen = screen
	-- (Its rounded corners are drawn over the top: nothing can be cut to a curve.)
	local rim = Look.box(body, "Rim", UDim2.fromOffset(size.X, size.Y), UDim2.fromOffset(BEZEL, BEZEL))
	rim.ZIndex = 8
	Look.round(rim, 33)
	Look.edge(rim, Skin.BLACK, BEZEL)

	local bar = Look.box(body, "Bar", UDim2.fromOffset(size.X, BAR), UDim2.fromOffset(BEZEL, BEZEL))
	bar.ZIndex = 9
	local back = Skin.key(bar, "Back", "back", function()
		front()
	end)
	back.Position = UDim2.fromOffset(6, 3)
	back.Visible = false
	parts.back = back
	local cross = Skin.key(bar, "Close", "cross", function()
		Handset.close()
	end)
	cross.AnchorPoint = Vector2.new(1, 0)
	cross.Position = UDim2.new(1, -6, 0, 3)
	local pill = Look.box(bar, "Pill", UDim2.fromOffset(112, 28), UDim2.new(1, -56, 0, 11), Skin.BLACK, 0.42)
	pill.AnchorPoint = Vector2.new(1, 0)
	pill.Visible = false
	Look.round(pill, -1)
	parts.pill = pill
	parts.pillText = Skin.text(pill, "When", 14, "Bold")
	parts.pillText.Size = UDim2.fromScale(1, 1)
	local home = Look.box(body, "Home", UDim2.fromOffset(118, 4), UDim2.new(0.5, 0, 1, -BEZEL - 5), Skin.WHITE, 0.35)
	home.AnchorPoint = Vector2.new(0.5, 1)
	home.ZIndex = 9
	Look.round(home, -1)

	-- What opens it, while they're up in the arena with nothing to do. (At home it's one of HomeHud's.)
	local b, plate = Look.brick(g, "OpenPhone", UDim2.fromOffset(if small then 64 else 84, if small then 78 else 104), Look.VIOLET, function()
		Handset.open()
	end)
	b.AnchorPoint = Vector2.new(1, 0.5)
	b.Position = UDim2.new(1, if small then -14 else -22, 0.5, if small then -34 else -30)
	b.Visible = false
	local box = Look.box(plate, "GlyphBox", UDim2.new(1, 0, 1, if small then -20 else -26))
	Handset.glyph(box, if small then 46 else 64)
	local t = Look.text(plate, "Does", if small then 14 else 18, true)
	t.Text = "Phone"
	t.AnchorPoint = Vector2.new(0, 1)
	t.Position = UDim2.new(0, 0, 1, if small then -1 else -2)
	t.Size = UDim2.new(1, 0, 0, if small then 19 else 24)
	Look.outline(t, 2.5)
	parts.button, parts.buttonScale = b, Instance.new("UIScale")
	parts.buttonScale.Parent = b

	-- And an arrow of a sign that points at it: nobody should sit a wait out because they didn't see it.
	local words, big = "Play while you wait!", if small then 18 else 26
	local long, deep = math.ceil(Look.wide(words, big, true)) + (if small then 26 else 36), if small then 44 else 56
	local sign = Instance.new("TextButton")
	sign.Name = "Nudge"
	sign.Text = ""
	sign.AutoButtonColor = false
	sign.BackgroundTransparency = 1
	sign.Size = UDim2.fromOffset(long + deep / 2, deep)
	sign.AnchorPoint = Vector2.new(1, 0.5)
	sign.Visible = false
	sign.Parent = g
	sign.Activated:Connect(function()
		Handset.open()
	end)
	local function piece(name: string, x: number, wide_: number, high_: number, z: number, line: boolean): Frame
		local p = Look.box(sign, name, UDim2.fromOffset(wide_, high_), UDim2.fromOffset(x, (deep - high_) / 2), Palette.Yellow)
		p.ZIndex = z
		if line then
			Look.edge(p, Look.INK, 3)
		end
		return p
	end
	local tip = piece("Tip", long, deep * 0.707, deep * 0.707, 1, true)
	tip.AnchorPoint = Vector2.new(0.5, 0.5)
	tip.Position = UDim2.fromOffset(long, deep / 2)
	tip.Rotation = 45
	Look.round(piece("Plank", 0, long - 12, deep, 2, true), 12)
	piece("End", long - 30, 30, deep, 2, true)
	-- (Over the lines between them, so it's all one arrow.)
	piece("Join", long - 36, 36, deep, 3, false)
	piece("Join", long - 6, 11, deep - 12, 3, false)
	local say = Look.text(sign, "Say", big, true, Look.INK)
	say.Text = words
	say.Size = UDim2.fromOffset(long + 4, deep)
	say.ZIndex = 4
	parts.nudge = sign
end

function Handset.mount(parent: Instance, screen: Vector2, isTouch: boolean)
	local was, doing = on, if current then current.name else nil
	quit()
	unwall()
	if gui then
		gui:Destroy()
	end
	table.clear(parts)
	room, touch = screen, isTouch
	on, age, said = false, 9, ""
	gui, stage = Look.gui(parent, "Phone", 18)
	build()
	if was then
		Handset.open(doing)
		age = 9
	end
end

function Handset.on(): boolean
	return on
end
-- `doing`: straight to one of its apps. Left in the middle of a game, it's still there.
function Handset.open(doing: string?)
	if on or not stage then
		return
	end
	on, age, known = true, 0, true
	Handset.onOpen()
	parts.body.Visible = true
	Sounds.play("open")
	if doing then
		open(doing)
	elseif not current then
		front()
	elseif current.app.key then
		take()
	end
end
function Handset.close(quiet: boolean?)
	if not on then
		return
	end
	on, age = false, 0
	release()
	local c = current
	if c and c.app.pause then
		c.app.pause()
	end
	if quiet ~= true then
		Sounds.play("close")
	end
end

function Handset.news(e: any)
	Gram.news(e)
end

export type View = {
	free: boolean, -- there's nothing else they should be doing
	button: boolean, -- draw what opens it (they're in the arena)
	left: number?, -- seconds until a round they could play begins
	aside: boolean?, -- at home: PLAY and the rest are down the right
}
function Handset.step(now: number, dt: number, v: View)
	if not gui then
		return
	end
	if on and not v.free then
		Handset.close(true)
	end
	-- What opens it: a shake now and then, so it's noticed.
	local b = parts.button :: GuiObject
	b.Visible = v.button and v.free and not on
	if b.Visible then
		wiggle = (wiggle + dt) % 6
		b.Rotation = if wiggle < 0.6 and not Handset.calm() then math.sin(wiggle * 32) * 5 * (1 - wiggle / 0.6) else 0
		shown += dt
	else
		wiggle, shown = 0, 0
	end
	-- (Till they've opened it once, for as long as there's a wait. After that, for the first few seconds of one.)
	local nudge = parts.nudge :: GuiObject
	nudge.Visible = b.Visible and (not known or shown < 7)
	if nudge.Visible then
		local hop = if Handset.calm() then 0 else math.abs(math.sin(shown * 4.2))
		nudge.Position = b.Position - UDim2.fromOffset(b.Size.X.Offset + 8 + hop * (if small then 9 else 14), 0)
		parts.buttonScale.Scale = 1 + (if Handset.calm() then 0 else 0.07 * (1 - hop))
	else
		parts.buttonScale.Scale = 1
	end
	local body = parts.body :: GuiObject
	if not on and age > GO then
		if body.Visible then
			body.Visible = false
			-- (Only a game they're in the middle of is worth keeping.)
			local c = current
			local peek = if c then (c.app :: any).peek else nil
			if not (c and c.app.pause and peek and peek().state == "held") then
				quit()
				unwall()
				if parts.front then
					parts.front:Destroy()
					parts.front, parts.clock, parts.until_ = nil, nil, nil
				end
				parts.back.Visible = false
			end
		end
		return
	end
	age += dt
	local x = math.clamp(age / GO, 0, 1)
	local out = if on then (1 - x) ^ 3 else x * x
	body.Position = UDim2.new(if small then 0.5 else 1, if small then 0 elseif v.aside then -262 else -26, 0.5, out * (room.Y + 60))
	if not on then
		return
	end

	local left = v.left
	local text = if left then "Round in " .. clock(left) else ""
	if text ~= said then
		said = text
		parts.pillText.Text = text
		parts.pill.Size = UDim2.fromOffset(math.ceil(Look.wide(text, parts.pillText.TextSize, false)) + 24, 28)
	end
	parts.pill.Visible = left ~= nil and current ~= nil
	local soon = left ~= nil and left < 6
	parts.pillText.TextColor3 = if soon then Skin.AMBER else Skin.WHITE
	if parts.clock then
		parts.clock.Text = if left then clock(left) else ""
		parts.until_.Text = if left then "until the next round" else "Pick something to do!"
		parts.until_.Position = UDim2.fromOffset(parts.until_.Position.X.Offset, if left then (if small then 92 else 126) else (if small then 66 else 78))
	end
	local w = wall
	if w and w.page.Parent then
		-- (Stood still: it breathes, it blinks, and now and then it looks round at them.)
		local thread, began = w.growing, os.clock()
		while thread and os.clock() - began < 0.002 do
			coroutine.resume(thread)
			if coroutine.status(thread) == "dead" then
				thread, w.growing = nil, nil
			end
		end
		local to = w.set.camera.CFrame.Position - spot
		Set.pose(w.pet, CF(spot) * A(0, math.pi + math.atan2(to.X, to.Z) - 0.3, 0), now * 0.6, 0, w.set.camera.CFrame.Position)
		Set.shut(w.pet, if (now * 0.21) % 1 < 0.03 then 1 else 0)
		Fur.lay(w.coat)
	end
	local c = current
	if c then
		c.app.step(now, dt)
	end
end

-- (A key nobody else wanted.) True: it was the phone's.
function Handset.key(key: Enum.KeyCode, can: boolean): boolean
	if key == Enum.KeyCode.P then
		if on then
			Handset.close()
			return true
		elseif can then
			Handset.open()
			return true
		end
	elseif on and (key == Enum.KeyCode.ButtonB or key == Enum.KeyCode.Backspace) then
		if current then
			front()
		else
			Handset.close()
		end
		return true
	end
	return false
end

function Handset.peek()
	return { on = on, current = current, parts = parts, open = open, front = front, size = size, bound = bound, best = best, mine = mine, favourite = favourite }
end

return Handset
