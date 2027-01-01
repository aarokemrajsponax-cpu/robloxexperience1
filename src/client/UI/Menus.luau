--!strict
-- The menus: your pets (and the book of every pet, with the odds), the weapon rack, how to play, and
-- settings. Each is drawn from what the server last said about you, and redrawn when that changes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Art = require(ReplicatedStorage.Shared.Art)
local Awards = require(ReplicatedStorage.Shared.Awards)
local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Party = require(ReplicatedStorage.Shared.Party)
local Pet = require(ReplicatedStorage.Shared.Models.Pet)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Products = require(ReplicatedStorage.Shared.Products)
local Seasons = require(ReplicatedStorage.Shared.Seasons)
local Short = require(ReplicatedStorage.Shared.Short)
local Buy = require(script.Parent.Buy)
local Calendar = require(script.Parent.Calendar)
local Dress = require(script.Parent.Dress)
local GateMenu = require(script.Parent.GateMenu)
local Goals = require(ReplicatedStorage.Shared.Goals)
local Mastery = require(ReplicatedStorage.Shared.Mastery)
local Presents = require(ReplicatedStorage.Shared.Presents)
local Road = require(ReplicatedStorage.Shared.Road)
local Storm = require(ReplicatedStorage.Shared.Storm)
local Try = require(ReplicatedStorage.Shared.Try)
local Signature = require(ReplicatedStorage.Shared.Signature)
local Hud = require(script.Parent.Hud)
local Look = require(script.Parent.Look)
local LuckMenu = require(script.Parent.LuckMenu)
local Spare = require(script.Parent.Parent.Spare)
local Skin = require(script.Parent.Parent.Phone.Skin)
local OwnerPanel = require(script.Parent.OwnerPanel)
local Panel = require(script.Parent.Panel)

local E = Config.Economy
local Menus = {}

-- Set by Controllers/Home: asks the server for something.
Menus.ask = function(_what: string, _about: any) end
-- Set by Controllers/Home: a setting was changed (it takes effect at once).
Menus.onSetting = function(_settings: any) end
Menus.touch = false -- no keyboard
Menus.me = 0 -- this player's UserId, and what their pets earn a second (set by Controllers/Home)
Menus.income = 0
-- Draws the open menu again if what it shows has changed (or `anyway`). (Filled in below.)
Menus.draw = function(_anyway: boolean?) end

local save: any = nil
local window: Panel.Window? = nil
local drawn = "" -- what the open menu was last drawn from
local tab, page, chosen = "Mine", 1, 0
local rolled = 0 -- how far down a page of pictures is

-- Where to look at each from: the usual place, or as far back as it takes for its wings and antlers to be in
-- the picture. Worked out once for each.
local LENS = 27
local views: { [string]: { at: Vector3, back: number } } = {}
local function view(key: string, world: Instance): { at: Vector3, back: number }
	local known = views[key]
	if known then
		return known
	end
	local at, from = Vector3.new(0, 1.85, 0), Vector3.new(-2.6, 0.85, -9.4)
	local frame = CFrame.lookAt(at + from, at)
	local wide = math.tan(math.rad(LENS / 2)) * 0.95
	local spots = {}
	for _, p in world:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 then
			local half = p.Size / 2
			for k = 0, 7 do
				table.insert(spots, frame:PointToObjectSpace(p.CFrame * Vector3.new(if k % 2 == 0 then half.X else -half.X, if k // 2 % 2 == 0 then half.Y else -half.Y, if k // 4 == 0 then half.Z else -half.Z)))
			end
		end
	end
	local v = { at = at, back = 1 }
	local far = from.Magnitude
	local left, right, low, high, over = math.huge, -math.huge, math.huge, -math.huge, 0
	for _, s in spots do
		left, right, low, high = math.min(left, s.X), math.max(right, s.X), math.min(low, s.Y), math.max(high, s.Y)
		over = math.max(over, math.abs(s.X) / wide + s.Z, math.abs(s.Y) / wide + s.Z)
	end
	if over > 0 then
		-- (Too big for it: from the middle of it, and further off.)
		local x, y, need = (left + right) / 2, (low + high) / 2, 0
		for _, s in spots do
			need = math.max(need, math.abs(s.X - x) / wide + s.Z + far, math.abs(s.Y - y) / wide + s.Z + far)
		end
		v = { at = at + frame.RightVector * x + frame.UpVector * y, back = math.max(0.9, need / far) }
	end
	views[key] = v
	return v
end
local function pet(parent: Instance, id: string, dark: boolean?, coat: string?): Hud.Picture
	local finish = Pets.bare(coat) -- (a picture's as big as its box, however big the pet is)
	-- (Its drawn picture; a gold or starlit one is the model itself, in its own metal.)
	local drawn = if finish then nil else Art.put(parent, "Pet", "pet " .. id)
	if drawn then
		if dark then
			drawn.ImageColor3 = Color3.new(0, 0, 0)
			drawn.ImageTransparency = 0.45
		end
		return drawn
	end
	local v = Look.model(parent, "Pet", function() end, Vector3.new(-2.6, 2.7, -9.4), Vector3.new(0, 1.85, 0), LENS)
	local function put()
		Pet.build(id, CFrame.new(), v:FindFirstChildOfClass("WorldModel"), finish)
		local from = view(id .. (finish or ""), v)
		local camera = v:FindFirstChildOfClass("Camera") :: Camera
		camera.CFrame = CFrame.lookAt(from.at + Vector3.new(-2.6, 0.85, -9.4) * from.back, from.at)
	end
	-- (The first of its kind takes some making: the menu doesn't wait for it.)
	if Pet.known(id, finish) then
		put()
	else
		Spare.later(v, put)
	end
	if dark then
		v.ImageColor3 = Color3.new(0, 0, 0)
		v.ImageTransparency = 0.45
	end
	return v
end
Menus.pet, Hud.pet = pet, pet :: any

-- A dark violet card. (Look.deep gives it another colour.)
local function card(parent: Instance, name: string, x: number, y: number, w: number, h: number, edge: Color3?, thick: number?): (Frame, UIStroke)
	local f = Look.box(parent, name, UDim2.fromOffset(w, h), UDim2.fromOffset(x, y), Look.WHITE)
	Look.round(f, 14)
	Look.shade(f, Color3.fromRGB(80, 68, 150), Color3.fromRGB(46, 37, 96))
	return f, Look.edge(f, edge or Color3.fromRGB(122, 108, 200), thick or 2)
end
local function words(parent: Instance, name: string, text: string, size: number, y: number, show: boolean?, colour: Color3?): TextLabel
	local t = Look.text(parent, name, size, show, colour or Look.WHITE)
	t.Text = text
	t.Position = UDim2.fromOffset(0, y)
	return t
end

---------------------------------------------------------------------------------------------------
-- Pets
---------------------------------------------------------------------------------------------------
local GREEN = Color3.fromRGB(140, 240, 120) -- money coming in
local QUIET = Color3.fromRGB(66, 48, 146) -- a page of a menu that isn't the one you're on
local function tabs(w: Panel.Window, names: { { string } })
	-- (Four of them: a little narrower, so there's still room for the name of the menu and the money.)
	local wide, high = if w.small then (if #names > 4 then 92 else 108) elseif #names > 4 then 96 elseif #names > 3 then 118 else 142, Panel.key(w.small)
	-- (And in a tall thin window, narrower still: every page can be got at.)
	wide = math.min(wide, (w.wide - (if w.small then 60 else 66)) // #names - 8)
	for k, n in names do
		local b = Look.button(w.head, "Tab" .. n[1], UDim2.fromOffset(wide, high), if tab == n[1] then Palette.Yellow else QUIET, n[2], if w.small then 15 else 19, function()
			tab, page, rolled = n[1], 1, 0
			Menus.draw(true)
		end)
		b.AnchorPoint = Vector2.new(1, 0.5)
		b.Position = UDim2.new(1, -(if w.small then 60 else 66) - (#names - k) * (wide + 8), 0.5, -2)
	end
end

-- What they have to spend, beside the pages: the window covers it on the screen behind.
local function purse(w: Panel.Window)
	local across = 0
	for _, c in w.head:GetChildren() do
		across += if c:IsA("TextButton") and string.sub(c.Name, 1, 3) == "Tab" then c.Size.X.Offset + 8 else 0
	end
	local wide, high = if w.small then 98 else 130, if w.small then 32 else 38
	local f = Look.box(w.head, "TabPurse", UDim2.fromOffset(wide, high), UDim2.new(1, -(if w.small then 62 else 70) - across, 0.5, -2), Look.INK, 0.25)
	f.AnchorPoint = Vector2.new(1, 0.5)
	Look.round(f, -1)
	Hud.icon(Look.box(f, "Coin", UDim2.fromOffset(high, high), UDim2.fromOffset(2, 0)), "Coin")
	local t = Look.text(f, "Amount", if w.small then 16 else 20, true, Palette.Yellow)
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.Position, t.Size = UDim2.fromOffset(high + 6, 0), UDim2.new(1, -high - 12, 1, 0)
	t.Text = Short.money(save.money)
end

local function mine(w: Panel.Window)
	local list = Economy.sorted(save.pets)
	local side = if w.small then 226 else 280
	local cols, rows = 4, if w.small then 2 else 3
	local foot = if w.small then 50 else 52
	local gap = 8
	local cw = (w.wide - side - gap * (cols + 1)) / cols
	local ch = (w.high - foot - gap * (rows - 1)) / rows
	local per = cols * rows
	local pages = math.max(1, math.ceil(#list / per))
	page = math.clamp(page, 1, pages)
	local picked: Economy.Owned? = nil
	for _, p in list do
		if p.uid == chosen then
			picked = p
		end
	end
	local current = picked or list[1]
	for n = 1, per do
		local at = (page - 1) * per + n
		local p = list[at]
		local x, y = ((n - 1) % cols) * (cw + gap), ((n - 1) // cols) * (ch + gap)
		if p then
			local b = Instance.new("TextButton")
			b.Name = "Pet" .. n
			b.Text = ""
			b.AutoButtonColor = false
			b.BorderSizePixel = 0
			b.BackgroundColor3 = Look.WHITE
			b.Size = UDim2.fromOffset(cw, ch)
			b.Position = UDim2.fromOffset(x, y)
			b.Parent = w.body
			Look.round(b, 14)
			local rarity = Look.rarity(Pets.byId[p.id].rarity)
			Look.deep(b, rarity)
			Look.edge(b, if current and p.uid == current.uid then Look.WHITE else Palette.shade(rarity, 0.3), if current and p.uid == current.uid then 4 else 2.5)
			pet(Look.box(b, "Art", UDim2.new(1, 0, 1, if w.small then -10 else -14), nil), p.id, false, Pets.coat(p))
			local t = words(b, "Earns", Short.money(Economy.petIncome(p)) .. "/s", if w.small then 14 else 17, 0, true, Look.WHITE)
			t.AnchorPoint = Vector2.new(0, 1)
			t.Position = UDim2.new(0, 0, 1, -3)
			Look.outline(t, 2)
			if p.level > 1 then
				local l = words(b, "Level", "Lv " .. p.level, if w.small then 13 else 14, 2, true, Palette.Yellow)
				l.Size = UDim2.fromOffset(40, 18)
				Look.outline(l, 2)
			end
			if p.size then
				LuckMenu.chip(b, p.size, if w.small then 17 else 20, UDim2.fromOffset(5, if p.level > 1 then 21 else 5))
			end
			if at > save.spaces then
				-- (In the collection, but there's no stand free for it.)
				local r = words(b, "Resting", "Resting", if w.small then 13 else 13, 2, true, Look.SOFT)
				r.TextXAlignment = Enum.TextXAlignment.Right
				r.Position = UDim2.fromOffset(-6, 2)
				Look.outline(r, 2)
			end
			b.Activated:Connect(function()
				Look.sound("click")
				chosen = p.uid
				Menus.draw(true)
			end)
		else
			local e = card(w.body, "Free" .. n, x, y, cw, ch)
			e.BackgroundTransparency = 0.6
			if at <= save.spaces then
				local t = words(e, "Free", "Win a cocoon", if w.small then 13 else 14, 0, true, Look.LILAC)
				t.Size = UDim2.fromScale(1, 1)
			end
		end
	end
	-- Under the grid: room on the stand, and pages.
	local y = w.high - foot + 6
	local room = words(w.body, "Room", string.format("Stands: %d of %d", math.min(#list, save.spaces), save.spaces), if w.small then 14 else 18, y, true)
	room.TextXAlignment = Enum.TextXAlignment.Left
	room.Size = UDim2.fromOffset(150, foot - 6)
	Look.outline(room, 2)
	local price = Economy.spacePrice(save.spaces)
	if price then
		local b = Look.button(w.body, "Space", UDim2.fromOffset(if w.small then 168 else 200, foot - 6), if save.money >= price then Palette.Lime else Palette.StoneDark, "+1 stand  " .. Short.money(price), if w.small then 15 else 18, function()
			Menus.ask("space")
		end)
		b.Position = UDim2.fromOffset(if w.small then 142 else 164, y)
	end
	if pages > 1 then
		for k, step in { -1, 1 } do
			local b = Look.button(w.body, if step < 0 then "Back" else "Next", UDim2.fromOffset(foot, foot - 6), Palette.Blue, if step < 0 then "<" else ">", 20, function()
				page = math.clamp(page + step, 1, pages)
				Menus.draw(true)
			end)
			b.Position = UDim2.fromOffset(w.wide - side - gap - foot * (3 - k) - (2 - k) * 6, y)
		end
	end
	-- The one you've picked.
	local d, rim = card(w.body, "Picked", w.wide - side, 0, side, w.high)
	if not current then
		pet(Look.box(d, "Art", UDim2.new(1, 0, 0, w.high * 0.55), UDim2.fromOffset(0, 10)), "pup", true)
		local t = words(d, "None", "Your first pet is in the cocoon in your base.", if w.small then 14 else 17, w.high * 0.6, false, Look.LILAC)
		t.TextWrapped = true
		t.Size = UDim2.new(1, -20, 0, 60)
		t.Position = UDim2.fromOffset(10, w.high * 0.6)
		return
	end
	local about = Pets.byId[current.id]
	local colour = Look.rarity(about.rarity)
	rim.Color = colour
	local artHigh = w.high - (if w.small then 164 else 226)
	Look.deep(d, colour)
	pet(Look.box(d, "Art", UDim2.fromOffset(side, artHigh), UDim2.fromOffset(0, 4)), current.id, false, Pets.coat(current))
	-- Which one walks with you.
	local with = Economy.buddy(save.pets, save.buddy or 0)
	local out = with ~= nil and with.uid == current.uid
	local bh = if w.small then 44 else 52
	local walk = Look.button(d, "Walk", if w.small then UDim2.new(0.5, -13, 0, bh) else UDim2.fromOffset(116, 44), if out then Palette.Lime else Palette.Blue, if out then "With you" else "Take along", if w.small then 13 else 17, function()
		Menus.ask("buddy", current.uid)
	end)
	-- (On a phone it's beside Sell, where it leaves the picture clear.)
	walk.Position = if w.small then UDim2.new(0, 10, 1, -bh - 6) else UDim2.fromOffset(8, 8)
	-- Three alike can become one in the next finish.
	local finer = Economy.finer(current.finish)
	local alike = #Economy.twins(save.pets, current) + 1
	local fusing = false
	if finer and alike >= 2 then
		local can = alike >= Config.Fuse
		local fuse, says = nil :: any, nil :: any
		fuse, says = Look.button(d, "Fuse", UDim2.fromOffset(if w.small then 84 else 116, 44), if can then Palette.Gold else Palette.StoneDark, if can then "Fuse " .. Config.Fuse else "Fuse " .. alike .. "/" .. Config.Fuse, if w.small then 13 else 17, function()
			if not can then
				Look.sound("nope")
			elseif fusing then
				Menus.ask("fuse", current.uid)
			else
				fusing = true
				says.Text = "Sure?"
				-- (It's as big as the biggest of the three.)
				local size: string? = current.size
				for k, other in Economy.twins(save.pets, current) do
					size = if k < Config.Fuse then Economy.bigger(size, other.size) else size
				end
				local line = (d :: any).Income
				line.Text = Config.Fuse .. " become 1 " .. Pets.title(current.id, Pets.coat({ finish = finer, size = size }))
				line.TextColor3 = Palette.Yellow
				-- (Said before it's done: one fine pet can earn less than three plain ones, if there's room for all three.)
				local level, before, best = current.level, Economy.petIncome(current), current.mutation
				for k, other in Economy.twins(save.pets, current) do
					if k < Config.Fuse then
						level = math.max(level, other.level)
						before += Economy.petIncome(other)
						if other.mutation and (not best or Config.Mutations[other.mutation].order > Config.Mutations[best].order) then
							best = other.mutation
						end
					end
				end
				local after = Economy.petIncome({ uid = current.uid, id = current.id, level = level, finish = finer, mutation = best, size = size } :: any)
				local sums = (d :: any).Rarity
				sums.Text = Config.Fuse .. " earn " .. Short.money(before) .. "/s, it earns " .. Short.money(after) .. "/s"
			end
		end)
		fuse.AnchorPoint = Vector2.new(1, 0)
		fuse.Position = UDim2.new(1, -8, 0, 8)
	end
	if current.size then
		-- (At its feet; on a phone in the corner, where it leaves the picture clear.)
		local chip = LuckMenu.chip(d, current.size, if w.small then 22 else 30, if w.small then UDim2.fromOffset(8, 8) else UDim2.new(0.5, 0, 0, artHigh - 26))
		chip.AnchorPoint = if w.small then Vector2.zero else Vector2.new(0.5, 1)
	end
	local title = Pets.title(current.id, Pets.bare(Pets.coat(current))) .. (if current.no then " #" .. Short.exact(current.no) else "")
	-- (What it does in a battle that no other kind can: Config.Unleash.signs.)
	words(d, "Battle", "In battle: " .. Signature.of(current.id).name, if w.small then 12 else 16, artHigh - (if w.small then 16 else 22), true, Look.LILAC)
	words(d, "Name", title, math.min(if w.small then 18 else 24, math.floor((side - 12) / (#title * 0.54))), artHigh, true)
	words(d, "Rarity", Pets.tier(about.rarity) .. "  ·  Level " .. current.level .. " of " .. E.petLevels, if w.small then 13 else 16, artHigh + (if w.small then 21 else 29), true)
	words(d, "Income", Short.money(Economy.petIncome(current)) .. " a second", if w.small then 16 else 20, artHigh + (if w.small then 38 else 52), true, GREEN)
	local up = Economy.petPrice(current)
	local b1 = Look.button(d, "Upgrade", UDim2.new(1, -20, 0, bh), if up == nil then Palette.StoneDark elseif save.money >= up then Palette.Lime else Palette.StoneDark, if up then "Level up  " .. Short.money(up) else "Top level", if w.small then 17 else 21, function()
		Menus.ask("upgradePet", current.uid)
	end)
	b1.Position = UDim2.new(0, 10, 1, -(bh + (if w.small then 6 else 8)) * 2)
	local uid = current.uid
	local b2, does = nil :: any, nil :: any
	local sure = false
	b2, does = Look.button(d, "Sell", if w.small then UDim2.new(0.5, -13, 0, bh) else UDim2.new(1, -20, 0, bh), Palette.Red, (if w.small then "Sell " else "Sell for ") .. Short.money(Economy.petSells(current)), if w.small then 14 else 18, function()
		if #save.pets <= 1 then
			does.Text = if w.small then "Your only pet" else "It's your only pet!"
		elseif not sure then
			sure = true
			does.Text = if w.small then "Sure?" else "Sure? Press again"
		else
			Menus.ask("sellPet", uid)
		end
	end)
	b2.Position = if w.small then UDim2.new(0.5, 3, 1, -bh - 6) else UDim2.new(0, 10, 1, -(bh + 8))
end

local PetTone: { [string]: Color3 } = { Gold = Palette.Yellow, Starlit = Color3.fromRGB(186, 206, 255) }
local SHINES = { "Gold", "Starlit" }
local bookKind = "" -- (the kind of cocoon the book is open at)
-- What they'd found when they last looked: what's come since is marked as new, until they've seen it.
local looked: { [string]: boolean }? = nil
local fresh: { [string]: boolean } = {} -- (new to them, on the page that's open)
local freshOn = ""
local function book(w: Panel.Window)
	-- The kinds of cocoon across the top, with how far along each one is. Under them the one that's
	-- pressed: what it is, how often it turns up and what finding all of it does, set straight on the
	-- window like the heading it is; then a card for every pet inside, with how likely each is. At the
	-- foot, all of them together, and the finishes any pet can hatch in.
	local order = Economy.RARITIES
	local seen = looked or {}
	looked = seen
	local found, every, best = 0, 0, order[1]
	local news: { [string]: boolean } = {}
	for _, rarity in order do
		local have, all = Economy.set(save.found, rarity)
		found += have
		every += all
		best = if have > 0 then rarity else best
		for _, o in Economy.odds(rarity) do
			if save.found[o.id] and not seen[o.id] then
				news[rarity] = true
			end
		end
	end
	if not table.find(order, bookKind) then
		-- (Whichever has something new in it; or else the finest they've anything of.)
		bookKind = best
		for _, rarity in order do
			bookKind = if news[rarity] then rarity else bookKind
		end
	end
	if freshOn ~= bookKind then
		freshOn = bookKind
		table.clear(fresh)
	end
	for _, o in Economy.odds(bookKind) do
		if save.found[o.id] and not seen[o.id] then
			seen[o.id], fresh[o.id] = true, true
		end
	end
	news[bookKind] = false
	local done = Color3.fromRGB(178, 255, 140)
	local gap = if w.small then 5 else 8
	local cw, top = (w.wide - gap * (#order - 1)) / #order, if w.small then 62 else 104
	local shelf = Look.box(w.body, "Shelf", UDim2.fromOffset(w.wide, top))
	-- (One size for all ten names: the one the longest of them fits at.)
	local called = math.min(if w.small then 13 else 17, math.floor((cw - 6) / (9 * 0.56)))
	for k, rarity in order do
		local colour, on = Look.rarity(rarity), rarity == bookKind
		local have, all = Economy.set(save.found, rarity)
		local b = Instance.new("TextButton")
		b.Name = rarity
		b.Text = ""
		b.AutoButtonColor = false
		b.BorderSizePixel = 0
		b.BackgroundColor3 = Look.WHITE
		b.Size = UDim2.fromOffset(cw, top)
		b.Position = UDim2.fromOffset((k - 1) * (cw + gap), 0)
		b.Parent = shelf
		Look.round(b, 12)
		Look.shade(b, Look.ends(colour, if on then -0.25 else -0.6, if on then -0.55 else -0.82))
		Look.edge(b, if on then Look.WHITE else colour, if on then 3 else 1.5)
		local size = if w.small then 34 else 54
		local egg = Look.box(b, "EggBox", UDim2.fromOffset(size, size), UDim2.new(0.5, 0, 0, if w.small then 0 else 3))
		egg.AnchorPoint = Vector2.new(0.5, 0)
		Hud.eggIcon(egg, rarity)
		words(b, "Name", rarity, called, if w.small then 32 else 58, true)
		words(b, "Set", have .. " of " .. all, if w.small then 13 else 17, if w.small then 45 else 79, true, if have == all then done else Look.LILAC)
		if news[rarity] then
			local dot = Look.box(b, "New", UDim2.fromOffset(if w.small then 13 else 18, if w.small then 13 else 18), UDim2.new(1, if w.small then -16 else -23, 0, if w.small then 3 else 5), Palette.Yellow)
			Look.round(dot, -1)
			Look.edge(dot, Look.INK, 2)
		end
		b.Activated:Connect(function()
			Look.sound("click")
			bookKind = rarity
			Menus.draw(true)
		end)
	end
	-- The one that's open.
	local r, colour = Config.Rarities[bookKind], Look.rarity(bookKind)
	local _, all = Economy.set(save.found, bookKind)
	local foot = if w.small then 38 else 72
	local y0, high = top + gap * 2, w.high - top - foot - gap * 3
	local out = if w.small then 184 else 250
	local about = Look.box(w.body, "About", UDim2.fromOffset(out, high), UDim2.fromOffset(0, y0))
	local lift = math.floor(Config.Economy.setLift * 100 + 0.5) .. "%"
	local lines = {
		{ "Name", bookKind, if w.small then 24 else 36, true, Look.bright(colour), 1 },
		{ "Chance", "1 in " .. Short.count(Pets.cocoonIn(bookKind)) .. " cocoons", if w.small then 15 else 21, true, Look.WHITE, 1 },
		{ "Time", "Opens in " .. Short.time(r.open), if w.small then 13 else 17, false, Look.LILAC, 1 },
	} :: { { any } }
	-- (What there is for the lot: found, then all of them golden, then starlit.)
	local group = if all == 2 then "both" else "all " .. all
	local gives, tone = "All " .. all .. " starlit:\nNothing left to find!", done
	for k, page in { { save.found, "Find " .. group }, { save.shine.Gold, "Get " .. group .. " golden" }, { save.shine.Starlit, "Get " .. group .. " starlit" } } :: { { any } } do
		local has = Economy.set(page[1], bookKind)
		if has < all then
			gives, tone = page[2] .. (if k > 1 then " (" .. has .. ")" else "") .. ":\n+" .. lift .. " money, for good", if k == 1 then Look.WHITE else PetTone[SHINES[k - 1]]
			break
		end
	end
	table.insert(lines, { "Gives", gives, if w.small then 13 else 17, false, tone, 2 } :: { any })
	local apart = if w.small then 8 else 14 -- (over the last line, which is about something else)
	local needs = apart
	for _, l in lines do
		needs += math.floor(l[3] * 1.2 + 0.5) * l[6]
	end
	-- (With room to spare, the cocoon itself over the words.)
	local egg = math.min(high - needs - 12, 132)
	local y = (high - needs) / 2
	if egg >= 70 then
		y -= (egg + 6) / 2
		Hud.eggIcon(Look.box(about, "EggBox", UDim2.fromOffset(egg, egg), UDim2.fromOffset(6, y)), bookKind)
		y += egg + 6
	end
	for n, l in lines do
		local t = words(about, l[1], l[2], l[3], y, l[4], l[5])
		local tall = math.floor(l[3] * 1.2 + 0.5) * l[6]
		y += if n == #lines then apart else 0
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.TextYAlignment = Enum.TextYAlignment.Top
		t.Position, t.Size = UDim2.fromOffset(14, y), UDim2.fromOffset(out - 18, tall)
		t.TextWrapped = l[6] > 1
		y += tall
	end
	-- What's inside it. (One they haven't found is a shape in the dark, but how likely it is and what it
	-- earns are always there to read.)
	local inside = Economy.odds(bookKind)
	local pw = (w.wide - out - gap * #inside) / #inside
	for n, o in inside do
		local known, isNew = save.found[o.id] ~= nil, fresh[o.id] == true
		local p = Pets.byId[o.id]
		local f = card(w.body, "Pet" .. n, out + gap + (n - 1) * (pw + gap), y0, pw, high, if known then colour else nil, if known then 3 else 1.5)
		if known then
			Look.deep(f, colour)
		else
			-- (Under the ones they have, but light enough for its shape to show.)
			Look.shade(f, Color3.fromRGB(68, 57, 130), Color3.fromRGB(38, 30, 80))
		end
		-- (Whether they've ever had it golden, and starlit.)
		local dot = if w.small then 15 else 24
		for k, finish in SHINES do
			local had = save.shine[finish][o.id] == true
			local s = Look.box(f, finish, UDim2.fromOffset(dot, dot), UDim2.new(1, -(dot + 5) * (#SHINES + 1 - k) - 1, 0, 6), if had then PetTone[finish] else Look.INK, if had then 0 else 0.5)
			s.ZIndex = 3
			Look.round(s, -1)
			Look.edge(s, PetTone[finish], if w.small then 1.5 else 2, if had then 0 else 0.35)
		end
		local text = if w.small then 52 else 96
		local size, middle = math.min(pw - 8, high - text - 2), 2 + (high - text) / 2
		if known and r.show >= 2 then
			-- (Its own light behind it.)
			local halo = Look.box(f, "Shine", UDim2.fromOffset(size * 0.92, size * 0.92), UDim2.new(0.5, 0, 0, middle), Palette.Rarity[bookKind].glow, 0.78)
			halo.AnchorPoint = Vector2.new(0.5, 0.5)
			Look.round(halo, -1)
		end
		local art = Look.box(f, "Art", UDim2.fromOffset(size, size), UDim2.new(0.5, 0, 0, middle))
		art.AnchorPoint = Vector2.new(0.5, 0.5)
		pet(art, o.id, not known)
		local name = words(f, "Name", if known then p.name else "???", if w.small then 14 else 21, high - text, true, if known then Look.WHITE else Look.LILAC)
		name.Position, name.Size = UDim2.fromOffset(4, high - text), UDim2.fromOffset(pw - 8, if w.small then 18 else 30)
		words(f, "Odds", string.format("%d%% chance", math.floor(o.chance * 100 + 0.5)), if w.small then 14 else 20, high - (if w.small then 34 else 64), true, Palette.Yellow)
		words(f, "Income", Short.money(Economy.petIncome({ uid = 0, id = o.id, level = 1 })) .. "/s", if w.small then 13 else 17, high - (if w.small then 18 else 34), true, GREEN)
		-- (The finest are counted, all over the world: what the next one to hatch will be. A real number, or none.)
		local counts = ReplicatedStorage:FindFirstChild("Counts")
		local ever = if Pets.numbered(p.rarity) and counts then counts:GetAttribute(p.id) else nil
		if type(ever) == "number" then
			local tall = if w.small then 16 else 24
			local plate = Look.box(f, "Next", UDim2.fromOffset(math.min(pw - 10, if w.small then 92 else 142), tall), UDim2.new(0.5, 0, 0, high - text - tall - 1), Look.INK, 0.25)
			plate.AnchorPoint = Vector2.new(0.5, 0)
			plate.ZIndex = 3
			Look.round(plate, -1)
			local t = Look.text(plate, "Text", if w.small then 12 else 16, true, Palette.Yellow)
			t.Size = UDim2.fromScale(1, 1)
			t.Text = "Next is #" .. Short.exact(ever + 1)
		end
		-- (The biggest they've had it.)
		local biggest = (save.biggest or {})[o.id]
		if biggest then
			LuckMenu.chip(f, biggest, if w.small then 17 else 24, UDim2.fromOffset(5, if w.small then 27 else 36))
		end
		if isNew then
			local tag = Look.box(f, "New", UDim2.fromOffset(if w.small then 40 else 58, if w.small then 18 else 26), UDim2.fromOffset(5, 5), Palette.Yellow)
			tag.ZIndex = 3
			Look.round(tag, 8)
			Look.edge(tag, Look.INK, 2)
			local t = Look.text(tag, "Text", if w.small then 13 else 18, true, Look.INK)
			t.Size = UDim2.fromScale(1, 1)
			t.Text = "NEW"
		end
	end
	-- The foot.
	local f = Look.box(w.body, "Foot", UDim2.fromOffset(w.wide, foot), UDim2.fromOffset(0, w.high - foot), Look.WHITE)
	Look.round(f, 12)
	Look.shade(f, Look.NIGHT, Look.NIGHTEST)
	local part = w.wide * 0.42
	local function put(name: string, text: string, size: number, x: number, up: number, wide: number, tall: number, tone: Color3, bold: boolean?)
		local t = Look.text(f, name, size, bold ~= false, tone)
		t.Text = text
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.Position, t.Size = UDim2.fromOffset(x, up), UDim2.fromOffset(wide, tall)
	end
	put("Name", found .. " of " .. every .. " pets found", if w.small then 16 else 24, 14, if w.small then 1 else 9, part, if w.small then 20 else 30, if found == every then done else Look.WHITE)
	local along = Look.box(f, "Bar", UDim2.fromOffset(part - 14, if w.small then 9 else 14), UDim2.fromOffset(14, if w.small then 24 else 45), Look.LILAC, 0.8)
	Look.round(along, -1)
	Look.round(Look.box(along, "Fill", UDim2.fromScale(math.max(0.04, found / every), 1), nil, if found == every then done else Palette.Yellow), -1)
	local luck = Party.running("luck", Workspace:GetServerTimeNow())
	local half = (w.wide - part - 24) / 2
	for n, name in { "Gold", "Starlit" } do
		local x = Config.Finishes[name]
		local left = part + 24 + (n - 1) * half
		local size = foot - 6
		pet(Look.box(f, name, UDim2.fromOffset(size, size), UDim2.fromOffset(left, 3)), "fox", false, name)
		put(name .. "Name", x.name .. "  x" .. x.worth, if w.small then 14 else 18, left + size + 6, if w.small then 2 else 10, half - size - 8, if w.small then 18 else 26, PetTone[name])
		local had = 0
		for _, rarity in order do
			had += Economy.set(save.shine[name], rarity)
		end
		put(name .. "Odds", had .. " of " .. every .. "  (" .. tostring(x.chance * luck) .. "% each hatch)", 13, left + size + 6, if w.small then 20 else 38, half - size - 8, if w.small then 15 else 20, Look.WHITE)
	end
end

-- Trading up: five of a kind for a cocoon of the next. The kinds across the top, the five that would go
-- and what comes of them in the middle, and one button. A pet that's pressed stays; another goes instead.
local tradeKind = ""
local staying: { [number]: boolean } = {}
local function trade(w: Panel.Window)
	local need = Config.Trade
	local kinds, lots = {}, {}
	for _, rarity in Economy.RARITIES do
		if Economy.nextKind(rarity) then
			local list = Economy.tradable(save.pets, save.buddy or 0, rarity)
			table.insert(kinds, rarity)
			lots[rarity] = list
		end
	end
	if not lots[tradeKind] then
		-- (The finest they've enough of; failing that, the one they're nearest to.)
		local best = -1
		for k, rarity in kinds do
			local score = math.min(need, #lots[rarity]) * 100 + k
			if score > best then
				best, tradeKind = score, rarity
			end
		end
	end
	local gap = if w.small then 5 else 8
	local cw, top = (w.wide - gap * (#kinds - 1)) / #kinds, if w.small then 62 else 104
	for k, rarity in kinds do
		local colour, on, have = Look.rarity(rarity), rarity == tradeKind, #lots[rarity]
		local b = Instance.new("TextButton")
		b.Name = "Kind" .. rarity
		b.Text = ""
		b.AutoButtonColor = false
		b.BorderSizePixel = 0
		b.BackgroundColor3 = Look.WHITE
		b.Size = UDim2.fromOffset(cw, top)
		b.Position = UDim2.fromOffset((k - 1) * (cw + gap), 0)
		b.Parent = w.body
		Look.round(b, 12)
		Look.shade(b, Palette.shade(colour, if on then -0.25 else -0.6), Palette.shade(colour, if on then -0.55 else -0.82))
		Look.edge(b, if on then Look.WHITE else colour, if on then 3 else 1.5)
		local size = if w.small then 34 else 54
		local egg = Look.box(b, "EggBox", UDim2.fromOffset(size, size), UDim2.new(0.5, 0, 0, if w.small then 0 else 3))
		egg.AnchorPoint = Vector2.new(0.5, 0)
		Hud.eggIcon(egg, rarity)
		words(b, "Name", rarity, math.min(if w.small then 13 else 17, math.floor((cw - 6) / (#rarity * 0.56))), if w.small then 32 else 58, true)
		words(b, "Have", have .. "/" .. need, if w.small then 13 else 17, if w.small then 45 else 79, true, if have >= need then Color3.fromRGB(178, 255, 140) else Look.LILAC)
		b.Activated:Connect(function()
			Look.sound("click")
			tradeKind = rarity
			Menus.draw(true)
		end)
	end
	local better = Economy.nextKind(tradeKind) :: string
	local going: { Economy.Owned } = {}
	for _, p in lots[tradeKind] do
		if #going < need and not staying[p.uid] then
			table.insert(going, p)
		end
	end
	local bh = if w.small then 46 else 60
	local foot = if w.small then 20 else 28
	local y0, high = top + gap * 2, w.high - top - bh - foot - gap * 4
	local out = if w.small then 118 else 176 -- (what comes of it)
	local arrow = if w.small then 34 else 48
	local pw = (w.wide - out - arrow - gap * (need - 1)) / need
	for k = 1, need do
		local p = going[k]
		local x = (k - 1) * (pw + gap)
		if p then
			local about = Pets.byId[p.id]
			local b = Instance.new("TextButton")
			b.Name = "Going" .. k
			b.Text = ""
			b.AutoButtonColor = false
			b.BorderSizePixel = 0
			b.BackgroundColor3 = Look.WHITE
			b.Size = UDim2.fromOffset(pw, high)
			b.Position = UDim2.fromOffset(x, y0)
			b.Parent = w.body
			Look.round(b, 14)
			Look.edge(b, Look.rarity(about.rarity), 2)
			Look.deep(b, Look.rarity(about.rarity))
			local size = math.min(pw - 8, high - (if w.small then 36 else 48))
			local art = Look.box(b, "Art", UDim2.fromOffset(size, size), UDim2.new(0.5, 0, 0, (high - (if w.small then 34 else 46)) / 2))
			art.AnchorPoint = Vector2.new(0.5, 0.5)
			pet(art, p.id)
			if p.size then
				LuckMenu.chip(b, p.size, if w.small then 17 else 22, UDim2.fromOffset(5, 5))
			end
			words(b, "Name", about.name, math.min(if w.small then 14 else 17, math.floor((pw - 8) / (#about.name * 0.56))), high - (if w.small then 34 else 46), true)
			words(b, "Income", Short.money(Economy.petIncome(p)) .. "/s", if w.small then 13 else 15, high - (if w.small then 18 else 24), true, GREEN)
			b.Activated:Connect(function()
				Look.sound("click")
				staying[p.uid] = true
				Menus.draw(true)
			end)
		else
			local e = card(w.body, "Need" .. k, x, y0, pw, high)
			e.BackgroundTransparency = 0.6
			local t = words(e, "Text", "?", if w.small then 26 else 40, 0, true, Look.LILAC)
			t.Size = UDim2.fromScale(1, 1)
		end
	end
	local a = words(w.body, "Arrow", ">", if w.small then 30 else 44, 0, true, Palette.Yellow)
	a.Position, a.Size = UDim2.fromOffset(w.wide - out - arrow, y0), UDim2.fromOffset(arrow, high)
	local colour = Look.rarity(better)
	local f = card(w.body, "Better", w.wide - out, y0, out, high, colour, 3)
	Look.shade(f, Palette.shade(colour, -0.4), Palette.shade(colour, -0.75))
	local size = math.min(out - 10, high - (if w.small then 22 else 34))
	local egg = Look.box(f, "EggBox", UDim2.fromOffset(size, size), UDim2.new(0.5, 0, 0, (high - (if w.small then 18 else 30)) / 2))
	egg.AnchorPoint = Vector2.new(0.5, 0.5)
	Hud.eggIcon(egg, better)
	words(f, "Kind", better, if w.small then 16 else 23, high - (if w.small then 21 else 33), true)
	local kept = 0
	for _, p in lots[tradeKind] do
		kept += if staying[p.uid] then 1 else 0
	end
	local short = need - #going
	local ready = short <= 0
	local back = if w.small then 150 else 200
	local sure = false
	local b, does = nil :: any, nil :: any
	b, does = Look.button(w.body, "Trade", UDim2.fromOffset(w.wide, bh), if ready then Palette.Lime else Palette.StoneDark, if ready then "Trade these five for " .. Short.one(better) .. " cocoon" else string.format("%d more %s pet%s to go", short, tradeKind, if short == 1 then "" else "s"), if w.small then 19 else 25, function()
		if not ready then
			Look.sound("nope")
		elseif not sure then
			sure = true
			does.Text = "Sure? These five pets are gone for good"
		else
			local uids = {}
			for _, p in going do
				table.insert(uids, p.uid)
			end
			Menus.ask("trade", { kind = tradeKind, pets = uids })
		end
	end)
	b.Position = UDim2.fromOffset(0, w.high - bh - foot - gap)
	if kept > 0 then
		b.Size = UDim2.fromOffset(w.wide - back - gap, bh)
		local undo = Look.button(w.body, "Undo", UDim2.fromOffset(back, bh), Palette.Blue, "Keeping " .. kept .. ": undo", if w.small then 15 else 19, function()
			table.clear(staying)
			Menus.draw(true)
		end)
		undo.Position = UDim2.fromOffset(w.wide - back, w.high - bh - foot - gap)
	end
	words(w.body, "Foot", "Press a pet to keep it. Golden and starlit pets, and the one that walks with you, never go.", if w.small then 13 else 17, w.high - foot + 1, true, Look.SOFT)
end

-- The pets that aren't in ordinary cocoons: each season's own, soonest first, then Vespera's. Where
-- every one of them comes from, and when.
local function special(w: Panel.Window)
	local now = Workspace:GetServerTimeNow()
	local list: { { pet: Pets.Pet, from: string, when: string, at: number, colour: Color3, on: boolean } } = {}
	local running = Seasons.at(now).season.id
	for _, p in Pets.list do
		local r = Config.Rarities[p.rarity]
		if r.season then
			local s = Seasons.byId[r.season]
			local from, to = Seasons.when(r.season, now)
			table.insert(list, { pet = p, from = s.name, when = Seasons.short(from) .. " -\n" .. Seasons.short(to - 86400), at = from, colour = s.colour, on = r.season == running })
		elseif r.event and Config.Vespera.on then
			table.insert(list, { pet = p, from = "Beat Vespera", when = p.share .. "% chance", at = math.huge, colour = Palette.Purple, on = false })
		end
	end
	table.sort(list, function(a, b)
		return if a.at ~= b.at then a.at < b.at else a.pet.share > b.pet.share
	end)
	local cols = 8
	local rows = math.max(1, math.ceil(#list / cols))
	local gap = if w.small then 5 else 9
	local cw, ch = (w.wide - gap * (cols - 1)) / cols, (w.high - gap * (rows - 1)) / rows
	for n, x in list do
		local known = save.found[x.pet.id] ~= nil
		local f = card(w.body, "Special" .. n, ((n - 1) % cols) * (cw + gap), ((n - 1) // cols) * (ch + gap), cw, ch, if x.on then Palette.Yellow else x.colour, if x.on then 4 else 2)
		Look.deep(f, x.colour)
		local foot = if w.small then 63 else 111
		-- (No taller than it's wide, so that no wing is cut off.)
		local tall = math.min(ch - foot - 2, cw * 1.05)
		pet(Look.box(f, "Art", UDim2.new(1, 0, 0, tall), UDim2.fromOffset(0, 2 + (ch - foot - 2 - tall) / 2)), x.pet.id, not known)
		local function line(name: string, text: string, size: number, y: number, rowsOf: number, show: boolean, colour: Color3?)
			local t = words(f, name, text, size, ch - foot + y, show, colour)
			t.TextWrapped = true
			t.Position, t.Size = UDim2.fromOffset(4, ch - foot + y), UDim2.new(1, -8, 0, math.ceil(size * 1.12) * rowsOf)
		end
		if w.small then
			line("Name", if known then x.pet.name else x.from, 13, 0, 2, true)
			line("When", if x.on then "On now!" else x.when, 13, 29, 2, false, if x.on then Palette.Yellow else Look.WHITE)
		else
			line("Name", if known then x.pet.name else "???", 15, 0, 2, true)
			line("From", x.from, 13, 37, 2, true, Look.bright(x.colour))
			line("When", if x.on then "On now!" else x.when, 13, 73, 2, false, if x.on then Palette.Yellow else Look.WHITE)
		end
	end
end

---------------------------------------------------------------------------------------------------
-- Choosing one of many: pictures on the right, and the one you've picked, big, on the left
---------------------------------------------------------------------------------------------------
-- (`first`: of everything on the page that's sold for Robux, the one to look at. `done`: pressed, and it's on
-- its way.)
type Press = { text: string, colour: Color3, press: () -> (), name: string, robux: boolean?, holds: string?, first: boolean?, done: boolean? }
-- What Roblox asks this player for something, in Robux: asked of Roblox, because it isn't the same
-- everywhere. (Set by Controllers/Home.)
Menus.robux = function(_product: number): number?
	return nil
end
-- Whether Roblox lets this player pay towards a surprise at all. (Set by Controllers/Home.)
Menus.rush = function(): boolean
	return false
end
-- What sells a premium style.
local function seller(name: string): Products.Item?
	return if Config.Styles[name].season then Products.byId.Season else Products.selling("style", name)
end
local function offered(item: Products.Item?): boolean
	return item ~= nil and item.product > 0
end
-- (To the last one: a price is never rounded.)
local function exact(n: number): string
	local s = tostring(math.floor(n))
	return if #s > 3 then string.sub(s, 1, -4) .. "," .. string.sub(s, -3) else s
end
-- What it costs in Robux, beside Roblox's own mark. (Not known yet: Roblox's window says it before anyone pays.)
local function cost(item: Products.Item): string
	local price = Menus.robux(item.product)
	return if price then exact(price) else "Buy"
end
local function get(item: Products.Item): Press
	return {
		name = "Get" .. item.id,
		text = cost(item),
		colour = Palette.Lime,
		robux = true,
		press = function()
			Menus.ask("buy", item.id)
		end,
	}
end
LuckMenu.cost = cost
LuckMenu.ask = function(what: string, about: any)
	Menus.ask(what, about)
end
LuckMenu.again = function()
	Menus.draw(true)
end
-- Whether there are Luck Boosters to show this player: on sale or theirs, and allowed where they are.
function Menus.lucky(): boolean
	return save ~= nil and Menus.rush() and #LuckMenu.list(save) > 0
end
-- The chances for the cocoon in this nest, and what a booster does to them.
function Menus.luck(nest: number)
	if Menus.lucky() and Panel.current() ~= "Luck" then
		LuckMenu.at(nest)
		Menus.open("Luck")
	end
end
-- For what only comes in the Starter Pack: its page, where all that's in it can be seen.
local function inPack(): Press
	return {
		name = "SeePack",
		text = "See the pack",
		colour = Palette.Lime,
		press = function()
			Menus.open("Shop")
		end,
	}
end
local function dull(text: string): Press
	return {
		name = "Nothing",
		text = text,
		colour = Palette.StoneDark,
		press = function()
			Look.sound("nope")
		end,
	}
end
-- What they've just asked for a round with: the button says so from the moment it's pressed, before the server
-- has had time to answer. (It's put back if the answer's no, or if none ever comes.)
local asking: string? = nil
local ANSWER = 5 -- seconds
function Menus.refused(name: any)
	if asking ~= nil and asking == name then
		asking = nil
		Menus.draw(true)
	end
end
-- One round with something that's sold for Robux, if they've still got that to come. (nil: they haven't.) Once
-- they've asked, the button says it's coming until the round it's for, however often the menu's opened.
local function tryIt(name: string, wide: boolean?): Press?
	if save.trying == name or asking == name then
		return {
			name = "Next",
			text = "In Next Round",
			colour = Palette.Lime,
			done = true,
			press = function()
				Look.sound("click")
			end,
		}
	elseif asking or not Try.can(save, name) then
		return nil
	end
	return {
		name = "Try" .. name,
		text = if wide then "Try it free" else "Try free",
		colour = Palette.Blue,
		press = function()
			asking = name
			Menus.ask("try", name)
			Menus.draw(true)
			task.delay(ANSWER, function()
				Menus.refused(name)
			end)
		end,
	}
end
-- A tick, `size` across.
local function tick(parent: Instance, size: number, at: UDim2): Frame
	local f = Look.box(parent, "Tick", UDim2.fromOffset(size, size), at, Look.WHITE)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.ZIndex = 5
	Look.round(f, -1)
	Look.edge(f, Look.INK, 2)
	for k, s in { { 0.32, 0.35, 0.58, 45 }, { 0.56, 0.57, 0.5, -48 } } do
		local b = Look.box(f, "Stroke" .. k, UDim2.fromScale(s[1], 0.17), UDim2.fromScale(s[2], s[3]), Palette.shade(Palette.Lime, -0.35))
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Rotation = s[4]
		Look.round(b, -1)
	end
	return f
end
-- Pressed, and on its way: green, down on its lip, with a tick. The words go on two lines where there's no room
-- for one, and never come out smaller than they'd have to.
local function settled(f: Instance, d: Press, wide: number, high: number, size: number): TextButton
	local b, t = Look.button(f, d.name, UDim2.fromOffset(wide, high), d.colour, d.text, size, d.press)
	local face = b:FindFirstChild("Face") :: Frame
	face.Position = UDim2.fromOffset(0, 4)
	local across = math.min(24, size * 1.35)
	-- (A little smaller, sooner than on two lines.)
	local fits = t.TextSize * math.min(1, (wide - across - 18) / Look.wide(d.text, t.TextSize, true))
	if fits >= t.TextSize * 0.82 then
		t.TextSize = math.floor(fits)
		tick(face, across, UDim2.new(0, 8 + across / 2, 0.5, 0))
		t.Position, t.Size = UDim2.fromOffset(across + 11, 0), UDim2.new(1, -across - 16, 1, 0)
	else
		t.Text = "In Next\nRound"
		t.TextSize = math.min(t.TextSize, math.floor((high - 5) * 0.43))
		t.Position, t.Size = UDim2.fromOffset(3, 0), UDim2.new(1, -6, 1, 0)
		tick(b, 16, UDim2.new(1, -3, 1, -5))
	end
	return b
end
-- One button, or two side by side, along the foot of a card.
local function presses(f: Frame, list: { Press }, wide: number, high: number, pad: number, size: number, along: number?)
	local gap = if #list > 2 then 6 else 8
	local bw = (wide - pad * 2 - gap * (#list - 1)) / #list
	-- (Beside a price, what it is to try takes a bit less room than the price; what's said once it's been
	-- pressed takes a bit more, if there's room for that on one line.)
	local first = if #list == 2 and list[2].robux then (if list[1].done and bw > 100 then 0.58 else 0.47) else nil
	local at = pad
	for k, d in list do
		if first then
			bw = (wide - pad * 2 - gap) * (if k == 1 then first else 1 - first)
		end
		local x = at
		at += bw + gap
		if d.done then
			settled(f, d, bw, high, size).Position = UDim2.new(0, x, 1, -high - pad)
			continue
		end
		local b, t
		if d.robux then
			-- (The price is the bigger of the two, when there's something beside it.)
			b, t = Buy.button(f, d.name, UDim2.fromOffset(bw, high), d.text, if first then math.floor(size * 1.2) else size, d.press, along, d.first)
		else
			b, t = Look.button(f, d.name, UDim2.fromOffset(bw, high), d.colour, d.text, size, d.press)
		end
		b.Position = UDim2.new(0, x, 1, -high - pad)
		if d.holds then
			-- (Its number, small, in the corner of a picture.)
			local across = math.min(bw - 6, high - 6)
			local box = Look.box(t.Parent :: Instance, "Holds", UDim2.fromOffset(across, across), UDim2.fromScale(0.5, 0.5))
			box.AnchorPoint = Vector2.new(0.5, 0.5)
			Hud.icon(box, d.holds)
			t.Size, t.Position = UDim2.fromOffset(18, 18), UDim2.fromOffset(3, 1)
			t.TextSize = 15
			t.ZIndex = 5
		end
	end
end

local function bar(parent: Instance, name: string, wide: number, high: number, share: number, colour: Color3): Frame
	local back = Look.box(parent, name, UDim2.fromOffset(wide, high), nil, Look.INK, 0.5)
	Look.round(back, -1)
	local fill = Look.box(back, "Fill", UDim2.fromScale(math.clamp(share, 0, 1), 1), nil, colour)
	Look.round(fill, -1)
	fill.Visible = share > 0.02
	return back
end

local function wrap(t: TextLabel)
	t.TextWrapped = true
end

-- The ones sold for Robux that they have, or could: in order.
local function premium(kind: string, list: { [string]: any }, kept: { [string]: boolean }): { string }
	local out: { string } = {}
	for name, x in list do
		if x.premium and (kept[name] or offered(Products.selling(kind, name))) then
			table.insert(out, name)
		end
	end
	table.sort(out, function(a, b)
		return list[a].order < list[b].order
	end)
	return out
end

-- `state`: "on" (in use), "own", "cash" (there's money for it), "short" (there isn't), "robux", or "earn".
type Pick = { name: string, title: string, tone: Color3, state: string, tag: string, rank: number?, picture: (box: Frame, w: number, h: number) -> () }
local picked: { [string]: string } = {} -- in each menu
local TAG: { [string]: Color3 } = { pack = Color3.fromRGB(255, 176, 170), on = Color3.fromRGB(140, 240, 120), cash = Color3.fromRGB(255, 214, 96), short = Color3.fromRGB(206, 188, 140) }
local function shelf(w: Panel.Window, list: { Pick }, cols: number, high: number): (Frame, Pick, number)
	local key = w.name .. tab
	local current = list[1]
	for _, o in list do
		if o.state == "on" and not picked[key] then
			current = o
		elseif o.name == picked[key] then
			current = o
		end
	end
	local side = if w.small then math.floor(w.wide * 0.35) else 330
	local gap = if w.small then 8 else 10
	local stage = card(w.body, "Stage", 0, 0, side, w.high)
	Look.deep(stage, current.tone)
	-- (A little room all round inside it, for the outlines of the ones at its edges.)
	local roll = Instance.new("ScrollingFrame")
	roll.Name = "Shelf"
	roll.BackgroundTransparency = 1
	roll.BorderSizePixel = 0
	roll.Position = UDim2.fromOffset(side + gap - 4, -4)
	roll.Size = UDim2.fromOffset(w.wide - side - gap + 8, w.high + 8)
	local rows = math.ceil(#list / cols)
	local needs = rows * (high + gap) - gap + 8
	local over = needs > w.high + 9
	roll.CanvasSize = UDim2.fromOffset(0, needs)
	roll.ScrollingEnabled = over
	roll.ScrollingDirection = Enum.ScrollingDirection.Y
	roll.ScrollBarThickness = if over then 5 else 0
	roll.ScrollBarImageColor3 = Look.LILAC
	roll.Parent = w.body
	local cw = math.floor((w.wide - side - gap * cols - (if over then 6 else 0)) / cols)
	for n, o in list do
		local b = Instance.new("TextButton")
		b.Name = o.name
		b.Text = ""
		b.AutoButtonColor = false
		b.BorderSizePixel = 0
		b.BackgroundColor3 = Look.WHITE
		b.Size = UDim2.fromOffset(cw, high)
		b.Position = UDim2.fromOffset(4 + ((n - 1) % cols) * (cw + gap), 4 + ((n - 1) // cols) * (high + gap))
		b.Parent = roll
		Look.round(b, 14)
		Look.deep(b, o.tone)
		local mine = o.name == current.name
		Look.edge(b, if mine then Look.WHITE elseif o.state == "on" then Palette.Lime else Palette.shade(o.tone, 0.35), if mine then 4 elseif o.state == "on" then 3.5 else 2, if mine or o.state == "on" then 0 else 0.35)
		local foot = if w.small then 41 else 50
		local art = Look.box(b, "Art", UDim2.fromOffset(cw, high - foot), UDim2.fromOffset(0, 3))
		art.ClipsDescendants = true
		o.picture(art, cw, high - foot)
		local rank = if o.rank then Mastery.about(o.rank) else nil
		if rank then
			-- (How good they are with it: a medal of its metal, with its number on.)
			local size = if w.small then 19 else 26
			local medal = Look.box(b, "Medal", UDim2.fromOffset(size, size), UDim2.new(1, -size - 5, 0, 5), rank.colour)
			medal.ZIndex = 3
			Look.round(medal, -1)
			Look.edge(medal, Look.WHITE, if w.small then 1.5 else 2)
			local number = Look.text(medal, "Number", if w.small then 13 else 17, true, Look.INK)
			number.Size = UDim2.fromScale(1, 1)
			number.Text = tostring(o.rank)
		end
		local t = Look.text(b, "Name", if w.small then 13.5 else 16, true)
		t.Text = o.title
		t.Position, t.Size = UDim2.new(0, 4, 1, -foot + 1), UDim2.new(1, -8, 0, if w.small then 18 else 22)
		Look.outline(t, 2)
		-- What it takes, or whether you have it.
		local paid = o.state == "robux"
		local plate = Look.box(b, "Plate", UDim2.new(1, -12, 0, if w.small then 18 else 21), UDim2.new(0, 6, 1, if w.small then -22 else -26), if paid then Buy.GOLD else Look.INK, if paid then 0 else 0.45)
		Look.round(plate, -1)
		local tag = Look.text(plate, "Tag", if w.small then 12 else 14, true, TAG[o.state] or Look.WHITE)
		tag.Text = o.tag
		tag.Position, tag.Size = UDim2.fromOffset(4, 0), UDim2.new(1, -8, 1, 0)
		if paid then
			Look.outline(tag, 1.5)
			Look.robux(tag)
		end
		b.Activated:Connect(function()
			Look.sound("click")
			rolled = roll.CanvasPosition.Y
			picked[key] = o.name
			Menus.draw(true)
		end)
	end
	roll.CanvasPosition = Vector2.new(0, math.min(rolled, math.max(0, needs - w.high - 8)))
	return stage, current, side
end
-- What's said under the big picture: its name, and a line about it.
local function told(w: Panel.Window, stage: Frame, title: string, line: string, y: number, side: number, high: number)
	local t = words(stage, "Name", title, if w.small then 23 else 32, y, true)
	t.Position, t.Size = UDim2.fromOffset(8, y), UDim2.fromOffset(side - 16, if w.small then 28 else 38)
	Look.outline(t, 3)
	local l = words(stage, "Line", line, if w.small then 13 else 17, 0, false, Look.WHITE)
	wrap(l)
	l.TextYAlignment = Enum.TextYAlignment.Top
	l.Position, l.Size = UDim2.fromOffset(12, y + (if w.small then 29 else 40)), UDim2.fromOffset(side - 24, high)
end
-- How a price in money is shown.
local function dear(price: number): (string, string)
	return if save.money >= price then "cash" else "short", Short.money(price)
end

---------------------------------------------------------------------------------------------------
-- Weapons
---------------------------------------------------------------------------------------------------
local WEAPON: { [string]: Color3 } = {
	Bat = Color3.fromRGB(214, 128, 62),
	Squeaker = Color3.fromRGB(214, 70, 74),
	Slap = Color3.fromRGB(226, 164, 40),
	Glove = Color3.fromRGB(58, 132, 224),
	Pillow = Color3.fromRGB(96, 158, 224),
	Trout = Color3.fromRGB(34, 142, 140),
	Lolly = Color3.fromRGB(222, 78, 140),
	Pan = Color3.fromRGB(104, 112, 146),
	Anchor = Color3.fromRGB(48, 84, 140),
	Wand = Color3.fromRGB(150, 92, 220),
	Scepter = Color3.fromRGB(150, 40, 74),
	Moon = Color3.fromRGB(98, 104, 220),
	Storm = Color3.fromRGB(46, 104, 196),
	Loot = Color3.fromRGB(178, 112, 40),
}
local BARS: { { any } } = { { "Damage", Palette.Red }, { "Steal", Palette.Orange }, { "Speed", Palette.Yellow }, { "Reach", Palette.Sky } }
local function weapons(w: Panel.Window)
	local list: { Pick } = {}
	local order: { string } = {}
	for name, x in Config.Weapons do
		if not x.premium then
			order[x.order] = name
		end
	end
	for _, name in premium("weapon", Config.Weapons, save.weapons) do
		table.insert(order, name)
	end
	for _, name in order do
		local x = Config.Weapons[name]
		local item = if x.premium then Products.selling("weapon", name) else nil
		local state, tag = dear(x.price)
		if save.weapon == name then
			state, tag = "on", "In hand"
		elseif save.weapons[name] then
			state, tag = "own", "Yours"
		elseif item and item.kind == "pack" then
			state, tag = "pack", "Pet Pack"
		elseif item then
			state, tag = "robux", cost(item)
		end
		table.insert(list, {
			name = name,
			title = x.name,
			tone = WEAPON[name] or Look.VIOLET,
			state = state,
			tag = tag,
			rank = if save.weapons[name] then Mastery.rank(save.mastery[name]) else nil,
			picture = function(box)
				Hud.weaponIcon(box, name)
			end,
		})
	end
	local gap = if w.small then 8 else 10
	local stage, o, side = shelf(w, list, 4, math.floor((w.high - gap * 2) / (if #list > 8 then 2.35 else 2)))
	local x = Config.Weapons[o.name]
	local bh, pad = if w.small then 44 else 56, if w.small then 8 else 12
	local line = if w.small then 32 else 44
	-- (One of theirs: how good they've got with it, just over the button.)
	local good = if save.weapons[o.name] then (if w.small then 24 else 34) else 0
	local top = w.high - bh - pad * 2 - line - (if w.small then 29 else 42) - good
	-- Its picture, and beside it how it does: all four against the best there is.
	local art = math.min(top - 4, side * 0.46)
	Hud.weaponIcon(Look.box(stage, "Art", UDim2.fromOffset(art, art), UDim2.fromOffset(4, (top - art) / 2 + 3)), o.name)
	local each = math.min(if w.small then 27 else 36, top / 4)
	local y = (top - each * 4) / 2 + 4
	for n, share in { x.damage / 20, x.grip / 39, 0.42 / x.cooldown, x.reach / 16 } do
		local across = side - art - 20
		local t = words(stage, BARS[n][1], BARS[n][1], if w.small then 12.5 else 16, 0, true)
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.Position, t.Size = UDim2.fromOffset(art + 8, y + (n - 1) * each), UDim2.fromOffset(across, each * 0.6)
		local bar = Look.box(stage, BARS[n][1] .. "Bar", UDim2.fromOffset(across, if w.small then 8 else 11), UDim2.fromOffset(art + 8, y + (n - 0.38) * each), Look.INK, 0.5)
		Look.round(bar, -1)
		Look.round(Look.box(bar, "Fill", UDim2.fromScale(math.clamp(share, 0.08, 1), 1), nil, BARS[n][2]), -1)
	end
	told(w, stage, x.name, x.line, top + 2, side, line)
	if good > 0 then
		local points = save.mastery[o.name] or 0
		local rank = Mastery.about(Mastery.rank(points))
		local to, share = Mastery.next(points)
		local up, size = w.high - bh - pad - good - (if w.small then 1 else 3), if w.small then 13 else 17
		local wide = if w.small then 58 else 82
		local b = bar(stage, "Good", side - pad * 2, good - (if w.small then 6 else 8), share, if to then Palette.shade(to.colour, -0.3) else (Mastery.about(Mastery.MOST) :: Mastery.Rank).colour)
		b.Position = UDim2.fromOffset(pad, up)
		local at = Look.text(b, "Rank", size, true, if rank then rank.colour else Look.WHITE)
		at.Text = if rank then rank.name else "New"
		at.TextXAlignment = Enum.TextXAlignment.Left
		at.Position, at.Size = UDim2.fromOffset(10, 0), UDim2.new(0, wide, 1, 0)
		Look.outline(at, 2)
		local far = Look.text(b, "Far", size, true, Look.WHITE)
		far.Text = if to then to.name .. "  " .. Short.count(points) .. "/" .. Short.count(to.at) else "All " .. Mastery.MOST .. " ranks!"
		far.TextXAlignment = Enum.TextXAlignment.Right
		far.Position, far.Size = UDim2.fromOffset(wide, 0), UDim2.new(1, -wide - 10, 1, 0)
		Look.outline(far, 2)
	end
	local item = if x.premium then Products.selling("weapon", o.name) else nil
	local press: Press
	if o.state == "robux" and item then
		press = get(item)
		press.first = true
	elseif o.state == "pack" then
		press = inPack()
	else
		press = {
			name = "Get",
			text = if o.state == "on" then "In hand" elseif o.state == "own" then "Use it" else "Buy  " .. o.tag,
			colour = if o.state == "on" or o.state == "short" then Palette.StoneDark else Palette.Lime,
			press = function()
				if o.state ~= "on" then
					Menus.ask("weapon", o.name)
				end
			end,
		}
	end
	press.name = "Get"
	local try = tryIt(o.name, true)
	presses(stage, if try then { try, press } else { press }, side, bh, pad, if try then (if w.small then 16 else 21) else (if w.small then 20 else 27))
end

---------------------------------------------------------------------------------------------------
-- Abilities, trails and auras
---------------------------------------------------------------------------------------------------
-- Which of the four buttons an ability is on: press to put it there, or to take it off. (Each shows what's
-- on it now.)
local function slots(name: string): { Press }
	local out: { Press } = {}
	for s = 1, Config.Slots do
		table.insert(out, {
			name = "Slot" .. s,
			text = tostring(s),
			colour = if save.slots[s] == name then Palette.Lime elseif save.slots[s] == "" then Palette.Blue else Look.VIOLET,
			holds = Config.Abilities[save.slots[s]] and Config.Abilities[save.slots[s]].icon,
			press = function()
				Menus.ask("ability", { name = name, slot = s })
			end,
		})
	end
	return out
end

-- One button for the lot, where there's no room for four: onto the first free one (or the last), or off it.
local function uses(name: string): Press
	local on = table.find(save.slots, name)
	return {
		name = "Use",
		text = if on then "On button " .. on else "Use it",
		colour = if on then Palette.Lime else Palette.Blue,
		press = function()
			Menus.ask("ability", { name = name, slot = on or table.find(save.slots, "") or Config.Slots })
		end,
	}
end

local ABILITY: { [string]: Color3 } = {
	Dash = Color3.fromRGB(38, 158, 130),
	Repel = Color3.fromRGB(58, 140, 232),
	Magnet = Color3.fromRGB(214, 70, 74),
	Wind = Color3.fromRGB(76, 176, 72),
	Shield = Color3.fromRGB(46, 116, 220),
	Decoy = Color3.fromRGB(130, 82, 220),
	Grip = Color3.fromRGB(226, 128, 44),
	Helper = Color3.fromRGB(104, 112, 146),
	Guard = Color3.fromRGB(122, 82, 200),
	Glitch = Color3.fromRGB(38, 134, 150),
	Freeze = Color3.fromRGB(62, 152, 224),
	Hop = Color3.fromRGB(44, 164, 116),
	Hook = Color3.fromRGB(196, 138, 34),
	Trap = Color3.fromRGB(232, 146, 26),
	Swap = Color3.fromRGB(214, 74, 142),
	Comet = Color3.fromRGB(206, 78, 38),
}
local function abilities(w: Panel.Window)
	local list: { Pick } = {}
	local order: { string } = {}
	for name, x in Config.Abilities do
		if not x.premium then
			order[x.order] = name
		end
	end
	for _, name in premium("ability", Config.Abilities, save.abilities) do
		table.insert(order, name)
	end
	for _, name in order do
		local x = Config.Abilities[name]
		local item = if x.premium then Products.selling("ability", name) else nil
		local state, tag = dear(x.price)
		local slot = table.find(save.slots, name)
		if slot then
			state, tag = "on", "Slot " .. slot
		elseif save.abilities[name] then
			state, tag = "own", "Yours"
		elseif item then
			state, tag = "robux", cost(item)
		end
		table.insert(list, {
			name = name,
			title = x.name,
			tone = ABILITY[name] or Look.VIOLET,
			state = state,
			tag = tag,
			picture = function(box)
				Hud.icon(box, x.icon)
			end,
		})
	end
	local gap = if w.small then 8 else 10
	local rows = math.ceil(#list / 4)
	local stage, o, side = shelf(w, list, 4, if w.small then math.floor((w.high - gap * 2) / (if rows > 2 then 2.35 else 2)) else math.floor((w.high - gap * (rows - 1)) / rows))
	local x = Config.Abilities[o.name]
	local bh, pad = if w.small then 44 else 56, if w.small then 8 else 12
	local line = if w.small then 32 else 44
	local top = w.high - bh - pad * 2 - line - (if w.small then 29 else 42)
	local art = Look.box(stage, "Art", UDim2.fromOffset(top - 6, top - 6), UDim2.fromOffset(side / 2, 5))
	art.AnchorPoint = Vector2.new(0.5, 0)
	Hud.icon(art, x.icon)
	-- How often it can be used.
	local pill = Look.box(stage, "Often", UDim2.fromOffset(if w.small then 62 else 84, if w.small then 24 else 30), UDim2.new(1, -8, 0, 8), Look.INK, 0.45)
	pill.AnchorPoint = Vector2.new(1, 0)
	Look.round(pill, -1)
	local often = Look.text(pill, "Wait", if w.small then 13 else 17, true)
	often.Text, often.Size = "Every " .. x.cooldown .. "s", UDim2.new(1, -8, 1, 0)
	often.Position = UDim2.fromOffset(4, 0)
	told(w, stage, x.name, x.line, top + 2, side, line)
	local item = if x.premium then Products.selling("ability", o.name) else nil
	local paid = if item then get(item) else dull("")
	paid.name, paid.first = "Get", true
	local try = if item and not save.abilities[o.name] then tryIt(o.name, true) else nil
	presses(stage, if save.abilities[o.name] then slots(o.name) elseif item then (if try then { try, paid } else { paid }) else {
		{
			name = "Get",
			text = "Buy  " .. Short.money(x.price),
			colour = if o.state == "cash" then Palette.Lime else Palette.StoneDark,
			press = function()
				Menus.ask("ability", { name = o.name })
			end,
		},
	}, side, bh, pad, if try then (if w.small then 16 else 21) else (if w.small then 20 else 27))
end

-- The ones for sale, dearest last, then the ones that are earned: by winning, and in season (only
-- this season's, and any you have).
local function styleList(kind: string): { string }
	local season = Seasons.running(Workspace:GetServerTimeNow()).season
	local list: { string } = {}
	for name, x in Config.Styles do
		local fits = x.kind == kind or (kind == "wings" and (x.kind == "crown" or x.kind == "sidekick"))
		if fits and (not x.season or save.styles[name] or x.season == season.id) and (not x.premium or save.styles[name] or offered(seller(name))) then
			table.insert(list, name)
		end
	end
	table.sort(list, function(a, b)
		local x, y = Config.Styles[a], Config.Styles[b]
		local i, j = if x.season then 99 else x.order, if y.season then 99 else y.order
		return if i ~= j then i < j else a < b
	end)
	return list
end

local function styles(w: Panel.Window)
	local kind = if tab == "Auras" then "aura" elseif tab == "Wings" then "wings" else "trail"
	local names = { { "Mine", "Trails" }, { "Auras", "Auras" } }
	if #styleList("wings") > 0 and (Config.Vespera.on or save.styles.MonarchWings or save.styles.VesperaCrown or save.styles.Bandit) then
		table.insert(names, { "Wings", if table.find(styleList("wings"), "Bandit") then "Extras" else "Wings" })
	end
	tabs(w, names)
	local running = Seasons.running(Workspace:GetServerTimeNow())
	local list: { Pick } = {}
	local how: { [string]: string } = {} -- what it takes, said whole
	for _, name in styleList(kind) do
		local x = Config.Styles[name]
		local item = if x.premium then seller(name) else nil
		local state, tag = "earn", ""
		if (save[x.kind] or "") == name then
			state, tag, how[name] = "on", "Wearing", "Looking good."
		elseif save.styles[name] then
			state, tag, how[name] = "own", "Yours", "It's yours. Put it on!"
		elseif x.won then
			local n = math.min(save.won, x.won)
			tag, how[name] = n .. "/" .. x.won .. " wins", string.format("Win %d rounds to earn it. You've won %d.", x.won, n)
		elseif x.stars then
			tag, how[name] = "Star " .. x.stars, "Reach Star " .. x.stars .. " to earn it."
		elseif item and item.kind == "pack" then
			state, tag, how[name] = "pack", "Pet Pack", "Only in the " .. (item.title :: string) .. "."
		elseif item then
			state, tag, how[name] = "robux", cost(item), if x.season then "Only sold this season." else "Always here for you."
		elseif x.season then
			local n = math.min((save.seasons[running.key] or { won = 0 }).won, Config.Season.goals[2])
			tag, how[name] = n .. "/" .. Config.Season.goals[2] .. " wins", string.format("Win %d rounds this season to earn it. You've won %d.", Config.Season.goals[2], n)
		elseif x.event then
			tag, how[name] = "Vespera", "Comes from beating Vespera."
		else
			state, tag = dear(x.price)
			how[name] = if state == "cash" then "You can get it now!" else Short.money(x.price - save.money) .. " to go."
		end
		table.insert(list, {
			name = name,
			title = x.name,
			tone = x.to:Lerp(x.colour, 0.25),
			state = state,
			tag = tag,
			picture = function(box, wide, high)
				Dress.tile(box, name, wide, high)
			end,
		})
	end
	local gap = if w.small then 8 else 10
	-- (More than two rows: the third shows a little, so it's plain there's more to roll down to.)
	local cols = 4
	local rows = math.ceil(#list / cols)
	local stage, o, side = shelf(w, list, cols, if w.small then math.floor((w.high - gap * 2) / (if rows > 2 then 2.35 else 2)) else 136)
	local x = Config.Styles[o.name]
	local bh, pad = if w.small then 44 else 56, if w.small then 8 else 12
	local line = if w.small then 17 else 24
	local top = w.high - bh - pad * 2 - line - (if w.small then 27 else 38)
	local box = Look.box(stage, "Art", UDim2.fromOffset(side - 8, top), UDim2.fromOffset(4, 5))
	box.ClipsDescendants = true
	Dress.stage(box, o.name, side - 8, top)
	told(w, stage, x.name, how[o.name], top + 3, side, line)
	local item = if x.premium then seller(o.name) else nil
	local press: Press
	if o.state == "robux" and item then
		press = get(item)
		press.name, press.first = "Get", true
	elseif o.state == "pack" then
		press = inPack()
		press.name = "Get"
	elseif o.state == "earn" then
		press = dull(o.tag)
		press.name = "Get"
	else
		press = {
			name = "Get",
			text = if o.state == "on" then "Take off" elseif o.state == "own" then "Wear it" else "Buy  " .. o.tag,
			colour = if o.state == "short" then Palette.StoneDark elseif o.state == "on" then Palette.Blue else Palette.Lime,
			press = function()
				Menus.ask("style", o.name)
			end,
		}
	end
	presses(stage, { press }, side, bh, pad, if w.small then 20 else 27)
end

---------------------------------------------------------------------------------------------------
-- The shop for Robux
---------------------------------------------------------------------------------------------------
-- Everything they'll get is said before they press; Roblox's own window says the price again and asks.
-- Each is a poster: the product's own picture, edge to edge, on a card in that picture's one colour.
local POSTER: { [string]: Color3 } = {
	Moon = Color3.fromRGB(38, 39, 104),
	Storm = Color3.fromRGB(20, 42, 102),
	Guard = Color3.fromRGB(52, 27, 112),
	Glitch = Color3.fromRGB(16, 56, 84),
	Freeze = Color3.fromRGB(26, 74, 146),
	Time1 = Color3.fromRGB(30, 88, 56),
	Time5 = Color3.fromRGB(126, 70, 20),
	Hatch = Color3.fromRGB(56, 28, 148),
	Auto = Color3.fromRGB(122, 72, 16),
	Call = Color3.fromRGB(28, 46, 112),
	Velvet = Color3.fromRGB(100, 24, 56),
	Emerald = Color3.fromRGB(20, 80, 54),
	Pack = Color3.fromRGB(104, 26, 44),
}
type Poster = { id: string, title: string, line: string, art: number, lit: boolean?, first: boolean?, presses: { Press } }
-- The one on a page to look at: this one if it's there to be bought, or the first that is. (Never one that's
-- theirs already, and never two.)
local function hero(list: { Poster }, id: string?)
	local on: Poster? = nil
	for _, o in list do
		for _, press in o.presses do
			if press.robux and (on == nil or o.id == id) then
				on = o
			end
		end
	end
	if on then
		on.first = true
	end
end
-- (`Look.room` in a window: five fit side by side on any screen, and never taller than they need be.)
local FIVE = 5
local function sizes(w: Panel.Window): (number, number, number, number)
	local gap = if w.small then 10 else 14
	local cw = (w.wide - gap * (FIVE - 1)) / FIVE
	local ch = math.min(w.high, cw + (if w.small then 112 else 142))
	return cw, ch, gap, (w.high - ch) / 2
end
-- The dark coming up from the foot of a picture, for the words that start there.
local function dusk(parent: Instance, colour: Color3, size: UDim2, at: UDim2, turn: number): Frame
	local f = Look.box(parent, "Dusk", size, at, colour)
	Look.shade(f, Look.WHITE, Look.WHITE, turn).Transparency = NumberSequence.new(1, 0)
	return f
end
local function poster(w: Panel.Window, o: Poster, x: number, k: number?): Frame
	local cw, ch, _, y = sizes(w)
	local colour = POSTER[o.id] or Look.NIGHT
	local f = Look.box(w.body, o.id, UDim2.fromOffset(cw, ch), UDim2.fromOffset(x, y), colour)
	Look.round(f, 16)
	Look.edge(f, if o.lit then Palette.Lime else Palette.shade(colour, 0.42), if o.lit then 4 else 2.5)
	local bh, pad = if w.small then 44 else 52, if w.small then 6 else 9
	local line = if w.small then 31 else 42
	local name = if w.small then 23 else 30
	local high = ch - bh - pad - line - name - (if w.small then 3 else 6)
	if o.art > 0 then
		Look.round(Art.whole(f, "Art", o.art), 16)
	else
		-- (No picture of its own yet.)
		Hud.icon(Look.box(f, "Art", UDim2.fromScale(1, 1)), "Gift")
	end;
	(f :: any).Art.Size = UDim2.fromOffset(cw, high + 8)
	if o.first then
		-- (The one to look at: a gold edge, and the light goes over its picture as well.)
		Buy.glint((f :: any).Art, k, true)
		Buy.halo(f, 1)
	end
	dusk(f, colour, UDim2.fromOffset(cw, 34), UDim2.fromOffset(0, high - 25), 90)
	local t = words(f, "Name", o.title, if w.small then 18.5 else 25, 0, true)
	t.Position, t.Size = UDim2.fromOffset(5, high), UDim2.fromOffset(cw - 10, name)
	Look.outline(t, if w.small then 2.5 else 3)
	local l = words(f, "Line", o.line, if w.small then 12.5 else 16, 0, false)
	wrap(l)
	l.Position, l.Size = UDim2.fromOffset(6, high + name), UDim2.fromOffset(cw - 12, line)
	presses(f, o.presses, cw, bh, pad, if #o.presses > 1 then (if w.small then 14 else 20) else (if w.small then 23 else 31), k)
	return f
end
-- (However many there are, in the middle.)
local function posters(w: Panel.Window, list: { Poster })
	local cw, _, gap = sizes(w)
	for k, o in list do
		poster(w, o, (w.wide - #list * (cw + gap) + gap) / 2 + (k - 1) * (cw + gap), k)
	end
end

local function powers(w: Panel.Window)
	local list: { Poster } = {}
	for _, item in Products.list do
		local name = item.gives or ""
		if item.kind == "weapon" then
			local x = Config.Weapons[name]
			local own = save.weapons[name] == true
			if own or offered(item) then
				local using = save.weapon == name
				local press: Press = if own
					then {
						name = "Use",
						text = if using then "In hand" else "Use it",
						colour = if using then Palette.StoneDark else Palette.Blue,
						press = function()
							if not using then
								Menus.ask("weapon", name)
							end
						end,
					}
					else get(item)
				local try = if own then nil else tryIt(name)
				table.insert(list, {
					id = item.id,
					title = x.name,
					line = x.line,
					art = item.picture,
					lit = using,
					presses = if try then { try, press } else { press },
				})
			end
		elseif item.kind == "ability" then
			local x = Config.Abilities[name]
			local own = save.abilities[name] == true
			if own or offered(item) then
				local try = if own then nil else tryIt(name)
				local press = if own then uses(name) else get(item)
				table.insert(list, { id = item.id, title = x.name, line = x.line, art = item.picture, lit = table.find(save.slots, name) ~= nil, presses = if try then { try, press } else { press } })
			end
		end
	end
	hero(list)
	posters(w, list)
end

-- What makes life easier: money that collects itself, more time in a round, no more waiting for a cocoon.
local function boosts(w: Panel.Window)
	local cw, ch, gap, y = sizes(w)
	local list: { Poster } = {}
	local auto = Products.byId.Auto
	if save.auto or offered(auto) then
		table.insert(list, {
			id = "Auto",
			title = "Auto Collect",
			line = "Pet money comes to you. No walk to the pad!",
			art = auto.picture,
			lit = save.auto,
			presses = { if save.auto then dull("It's on") else get(auto) },
		})
	end
	for _, item in Products.list do
		if item.kind == "time" and offered(item) then
			local count = item.count or 1
			table.insert(list, {
				id = item.id,
				title = if count > 1 then count .. " Extra Times" else "Extra Time",
				line = if count > 1 then "Five of them. Save them for the best rounds!" else "+" .. Config.Extra.seconds .. " seconds for everyone in the round.",
				art = item.picture,
				presses = { if save.extra + count <= Config.Extra.most then get(item) else dull("Bag's full") },
			})
		end
	end
	local item = Products.byId.Hatch
	local left = Economy.longest(save.hatching, Workspace:GetServerTimeNow())
	local rushing = save.rush > 0 or (offered(item) and Menus.rush())
	if offered(item) and Menus.rush() then
		table.insert(list, {
			id = "Hatch",
			title = "Hatch Now",
			line = "Opens every cocoon in your nests right now!",
			art = item.picture,
			presses = { if left < Config.Rush.least then dull("None waiting") else get(item) },
		})
	end
	local call = Products.byId.Call
	if offered(call) and Menus.rush() then
		local now = Workspace:GetServerTimeNow()
		table.insert(list, 1, {
			id = "Call",
			title = "Cocoon Storm",
			line = "10 minutes for everyone: two great cocoons a round!",
			art = call.picture,
			presses = { if (Storm.ends(now) or now) - now > Config.Storm.most then dull("It's on!") else get(call) },
		})
	end
	-- (All five, and there's no room beside them for what's theirs already: that's said on each instead.)
	local full = #list >= FIVE
	if full then
		for _, o in list do
			if o.id == "Time1" and save.extra > 0 then
				o.line = "You have " .. save.extra .. ". Press the clock's button in a round."
			elseif o.id == "Hatch" and save.rush > 0 then
				o.line = "You have " .. save.rush .. ", for when a cocoon is waiting."
				if left >= Config.Rush.use then
					o.presses = { {
						name = "UseHatch",
						text = "Use it",
						colour = Palette.Lime,
						press = function()
							Menus.ask("rush")
						end,
					} }
				end
			end
		end
	end
	-- (With cocoons to wait for, that's the one that does most for them just now.)
	hero(list, if left >= Config.Rush.least and save.rush == 0 then "Hatch" else nil)
	for k, o in list do
		local f = poster(w, o, (k - 1) * (cw + gap), k)
		if o.id == "Hatch" then
			-- (What's in a cocoon is up to chance, so what each can hold is a press away before anyone pays.)
			local b = Look.button(f, "Odds", UDim2.fromOffset(if w.small then 58 else 72, if w.small then 44 else 46), Look.VIOLET, "Odds", if w.small then 14 else 18, function()
				Menus.open("Pets")
				Menus.tab("Book")
			end)
			b.AnchorPoint, b.Position = Vector2.new(1, 0), UDim2.new(1, -5, 0, 5)
		end
	end
	if full then
		return
	end
	-- What they have already, in the room that's left.
	local x = #list * (cw + gap)
	local bag = card(w.body, "Bag", x, y, w.wide - x, ch)
	local narrow = #list == FIVE - 1 -- (a card's room: what each one says goes under its picture)
	local t = words(bag, "Title", if narrow then "Yours" else "Your boosts", if w.small then 20 else 27, if w.small then 8 else 12, true)
	Look.outline(t, 2.5)
	local rows: { { any } } = { { "Time", "Extra Time", if save.extra > 0 then "You have " .. save.extra else "None yet", if save.extra > 0 then "Press the clock's button in a round." else "One works in each round." } }
	if rushing then
		table.insert(rows, { "Hatch", "Hatch Now", if save.rush > 0 then "You have " .. save.rush elseif left > 0 then "Longest wait " .. Short.time(left) else "No cocoon waiting", if save.rush > 0 and left < Config.Rush.use then "For when a cocoon is waiting." else "" })
	end
	local head = if w.small then 40 else 56
	local high = math.min((ch - head - 8) / #rows - 6, if w.small then 104 else 130)
	for k, r in rows do
		local f = Look.box(bag, r[1], UDim2.new(1, -20, 0, high), UDim2.fromOffset(10, head + (k - 1) * (high + 7)), Look.INK, 0.6)
		Look.round(f, 12)
		local use = r[1] == "Hatch" and save.rush > 0 and left >= Config.Rush.use
		local function press(size: UDim2): GuiObject
			return Look.button(f, "UseHatch", size, Palette.Lime, "Use it", 17, function()
				Menus.ask("rush")
			end)
		end
		if narrow then
			local tall = if w.small then 18 else 24
			local art = high - (if use then 46 else tall) - tall - 6
			local box = Look.box(f, "IconBox", UDim2.fromOffset(art, art), UDim2.new(0.5, -art / 2, 0, 3))
			Hud.icon(box, r[1])
			local n = words(f, "Name", r[2], if w.small then 14 else 19, art + 3, true, Look.WHITE)
			n.Size = UDim2.new(1, 0, 0, tall)
			if use then
				local b = press(UDim2.new(1, -8, 0, 44))
				b.AnchorPoint, b.Position = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -3)
			else
				local s = words(f, "Wait", r[3], if w.small then 12.5 else 16, art + 3 + tall, true, Palette.Yellow)
				s.Size = UDim2.new(1, 0, 0, tall)
			end
			continue
		end
		local art = math.min(high - 10, w.wide * 0.1)
		Hud.icon(Look.box(f, "IconBox", UDim2.fromOffset(art, art), UDim2.new(0, 5, 0.5, -art / 2)), r[1])
		for n, p in { { "Name", r[2], if w.small then 16 else 22, true, Look.WHITE }, { "Wait", r[3], if w.small then 14 else 18, true, Palette.Yellow }, { "Line", r[4], if w.small then 12.5 else 15, false, Look.LILAC } } :: { { any } } do
			local at = high / 2 + (n - 2) * (if w.small then 21 else 28) - (if w.small then 10 else 13) + (if r[4] == "" then (if w.small then 10 else 14) else 0)
			local s = words(f, p[1], p[2], p[3], 0, p[4], p[5])
			s.TextXAlignment = Enum.TextXAlignment.Left
			s.Position, s.Size = UDim2.fromOffset(art + 14, at), UDim2.new(1, -art - 22 - (if use then 92 else 0), 0, if w.small then 20 else 26)
		end
		if use then
			local b = press(UDim2.fromOffset(84, 46))
			b.AnchorPoint, b.Position = Vector2.new(1, 0.5), UDim2.new(1, -8, 0.5, 0)
		end
	end
end

local function looks(w: Panel.Window)
	local now = Workspace:GetServerTimeNow()
	local running = Seasons.running(now)
	local cw, ch, gap, y = sizes(w)
	local x = 0
	local function wear(name: string, item: Products.Item): Press
		local on = save[Config.Styles[name].kind] == name
		if not save.styles[name] then
			return get(item)
		end
		return {
			name = "Wear",
			text = if on then "Take off" else "Wear it",
			colour = if on then Palette.StoneDark else Palette.Blue,
			press = function()
				Menus.ask("style", name)
			end,
		}
	end
	-- This season's own, on you, across three cards' room.
	local name, item = running.season.extra, Products.byId.Season
	if save.styles[name] or offered(item) then
		local s = Config.Styles[name]
		local wide = cw * 3 + gap * 2
		local f = card(w.body, "Season", 0, y, wide, ch, if save[s.kind] == name then Palette.Lime else Palette.Gold, 3.5)
		Look.deep(f, s.to)
		local art = Look.box(f, "Art", UDim2.fromOffset(wide * 0.54, ch - 10), UDim2.fromOffset(4, 5))
		art.ClipsDescendants = true
		Dress.stage(art, name, wide * 0.54, ch - 10)
		local left, across = wide * 0.56, wide * 0.44 - 14
		local small = w.small
		local tag = Look.box(f, "Tag", UDim2.fromOffset(if small then 116 else 150, if small then 26 else 34), UDim2.fromOffset(left, if small then 16 else 24), Palette.Gold)
		Look.round(tag, -1)
		local word = Look.text(tag, "Word", if small then 14 else 18, true)
		word.Text, word.Size = "This season", UDim2.fromScale(1, 1)
		Look.outline(word, 2)
		local t = words(f, "Name", s.name, if small then 31 else 42, 0, true)
		t.Position, t.Size, t.TextXAlignment = UDim2.fromOffset(left, if small then 48 else 66), UDim2.fromOffset(across, if small then 38 else 50), Enum.TextXAlignment.Left
		Look.outline(t, 3.5)
		-- (The real last day it's sold: the season's own.)
		local kind = if s.kind == "trail" then "A trail" else "An aura"
		local l = words(f, "Line", kind .. " you can only get now. " .. (if running.to > now then "Last day: " .. Seasons.short(running.to - 86400) .. "." else ""), if small then 14.5 else 19, 0, false)
		wrap(l)
		l.TextXAlignment, l.TextYAlignment = Enum.TextXAlignment.Left, Enum.TextYAlignment.Top
		l.Position, l.Size = UDim2.fromOffset(left, if small then 90 else 124), UDim2.fromOffset(across, if small then 56 else 76)
		local press = wear(name, item)
		local room, high = UDim2.fromOffset(across, if small then 50 else 62), if small then 26 else 35
		local b = if press.robux then Buy.button(f, press.name, room, press.text, high, press.press, 1, true) else Look.button(f, press.name, room, press.colour, press.text, high, press.press)
		b.AnchorPoint, b.Position = Vector2.new(0, 1), UDim2.new(0, left, 1, if small then -14 else -22)
		x = wide + gap
	end
	for _, o in Products.list do
		local gives = o.gives or ""
		if o.kind == "style" and (save.styles[gives] or offered(o)) then
			local s = Config.Styles[gives]
			poster(w, {
				id = o.id,
				title = s.name .. (if s.kind == "trail" then " Trail" else " Aura"),
				line = if s.kind == "trail" then "A deep red cape of light behind you." else "Cut gems circle you wherever you go.",
				art = o.picture,
				lit = save[s.kind] == gives,
				presses = { wear(gives, o) },
			}, x, 2 + x // (cw + gap))
			x += cw + gap
		end
	end
end

-- What's on the first page, if there's anything for them there: the Starter Pack, until it's theirs. (Not
-- before they've played a round: nobody's sold anything for a game they haven't seen.)
local function deals(): boolean
	return not save.pack and save.rides >= 1 and offered(Products.byId.Pack)
end
local function dealsPage(w: Panel.Window)
	local _, ch, _, y = sizes(w)
	local item, small = Products.byId.Pack, w.small
	local colour = POSTER.Pack
	local f = Look.box(w.body, "Pack", UDim2.fromOffset(w.wide, ch), UDim2.fromOffset(0, y), Look.WHITE)
	Look.round(f, 16)
	Look.shade(f, Color3.fromRGB(196, 58, 62), colour, 60)
	Look.edge(f, Palette.Gold, 3.5)
	-- Him, with his loot, across the left of it...
	local left = math.floor(w.wide * 0.4)
	local hero = Look.box(f, "Hero", UDim2.fromOffset(left, ch), nil, Look.WHITE, 1)
	hero.ClipsDescendants = true
	Buy.rays(hero, math.max(left, ch) * 1.12, UDim2.fromScale(0.5, 0.52), Color3.fromRGB(255, 150, 120))
	local v = Dress.bandit(hero, true)
	v.ZIndex = 2
	v.AnchorPoint = Vector2.new(0.5, 0.5)
	local across = math.min(left, ch) * 1.06
	v.Size, v.Position = UDim2.fromOffset(across, across), UDim2.fromScale(0.5, 0.5)
	-- ...and on the right what he's saying, the three things, and the price.
	local pad = if small then 10 else 16
	local x, wide = left + (if small then 2 else 6), w.wide - left - pad - (if small then 2 else 6)
	local title, line = if small then 27 else 42, if small then 14.5 else 20
	local t = words(f, "Name", item.title :: string, title, 0, true, Palette.Yellow)
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.Position, t.Size = UDim2.fromOffset(x, if small then 6 else 14), UDim2.fromOffset(wide, title + 6)
	Look.outline(t, if small then 3 else 4)
	local l = words(f, "Line", "He robbed you. Now he's on YOUR side!", line, 0, true, Look.WHITE)
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Position, l.Size = UDim2.fromOffset(x, (if small then 12 else 20) + title), UDim2.fromOffset(wide, line + 8)
	Look.outline(l, 2)
	local bh = if small then 46 else 60
	local top = title + line + (if small then 24 else 40)
	local high = ch - top - bh - pad - (if small then 8 else 14)
	local gap = if small then 7 else 12
	local each = (wide - gap * 2) / 3
	local name, says = if small then 19 else 26, if small then 29 else 40
	for k, o in {
		{
			"Bandit",
			"Goes everywhere with you",
			function(box: Frame)
				return Dress.bandit(box)
			end,
		},
		{
			Config.Weapons.Loot.name,
			"Bonks two at once",
			function(box: Frame)
				return Hud.weaponIcon(box, "Loot")
			end,
		},
		{
			Config.Styles.Scarf.name,
			"Flies out behind you",
			function(box: Frame)
				return Dress.scarf(box)
			end,
		},
	} :: { { any } } do
		local b = Look.box(f, "Part" .. k, UDim2.fromOffset(each, high), UDim2.fromOffset(x + (k - 1) * (each + gap), top), Look.INK, 0.55)
		Look.round(b, 12)
		local art = math.min(each, high - name - says - 2)
		local box = Look.box(b, "Art", UDim2.fromOffset(art, art), UDim2.new(0.5, -art / 2, 0, 2), Look.WHITE, 1)
		o[3](box).Size = UDim2.fromScale(1, 1)
		local n = words(b, "Name", o[1], if small then 14 else 20, 0, true)
		n.Position, n.Size = UDim2.new(0, 2, 1, -name - says), UDim2.new(1, -4, 0, name)
		local s = words(b, "Says", o[2], if small then 12 else 15, 0, false)
		wrap(s)
		s.Position, s.Size = UDim2.new(0, 4, 1, -says), UDim2.new(1, -8, 0, says - 3)
	end
	local b = Buy.button(f, "GetPack", UDim2.fromOffset(if small then 170 else 260, bh), cost(item), if small then 27 else 37, get(item).press, 1, true)
	b.Position = UDim2.fromOffset(x, ch - bh - pad)
	-- (True: none of the three is sold, won or given anywhere else.)
	local only = words(f, "Only", "Only in this pack. Yours for good!", if small then 13 else 17, 0, true, Look.WHITE)
	wrap(only)
	only.TextXAlignment = Enum.TextXAlignment.Left
	local from = x + (if small then 182 else 278)
	only.Position, only.Size = UDim2.fromOffset(from, ch - bh - pad), UDim2.fromOffset(w.wide - from - pad, bh)
end

-- Whether there's a shop to show this player: something on sale, or bought already.
function Menus.selling(): boolean
	return Products.any() or (save ~= nil and (save.extra > 0 or save.rush > 0 or save.auto or Menus.lucky() or #premium("weapon", Config.Weapons, save.weapons) + #premium("ability", Config.Abilities, save.abilities) > 0))
end
local function shop(w: Panel.Window)
	local pages = { { "Mine", "Powers" }, { "Boosts", "Boosts" }, { "Looks", "Looks" } }
	if deals() then
		table.insert(pages, 1, { "Deals", "Deals" })
	elseif tab == "Deals" then
		tab = "Mine"
	end
	if Menus.lucky() then
		table.insert(pages, { "Luck", "Luck" })
	elseif tab == "Luck" then
		tab = "Mine"
	end
	tabs(w, pages)
	if tab == "Deals" then
		dealsPage(w)
	elseif tab == "Luck" then
		LuckMenu.at(nil)
		LuckMenu.boosters(w, save)
	elseif tab == "Looks" then
		looks(w)
	elseif tab == "Boosts" then
		boosts(w)
	else
		powers(w)
	end
end

---------------------------------------------------------------------------------------------------
-- How to play, settings
---------------------------------------------------------------------------------------------------
local function guide(w: Panel.Window)
	local gap = 10
	local cw = (w.wide - gap * 3) / 4
	local foot = if w.small then 34 else 50
	for k, s in {
		{ "Lift", "Ride up", "Press PLAY. More players, faster start! Or press START NOW to fight bots.", Palette.Sky },
		{ "Grab", "Grab a cocoon", "Be the last to hold it when the clock hits zero.", Palette.Lime },
		{ "Paw", "Open it at home", "Every cocoon has a pet inside. Ten can open at once.", Palette.Purple },
		{ "Coin", "Grow", "Pets earn money for training, weapons and abilities.", Palette.Gold },
	} :: { { any } } do
		local f = card(w.body, "Step" .. k, (k - 1) * (cw + gap), 0, cw, w.high - foot, s[4], 3)
		Look.deep(f, s[4])
		local art = (w.high - foot) * 0.5
		local box = Look.box(f, "IconBox", UDim2.fromOffset(art, art), UDim2.new(0.5, 0, 0, 6))
		box.AnchorPoint = Vector2.new(0.5, 0)
		Hud.icon(box, s[1])
		words(f, "Title", k .. ". " .. s[2], if w.small then 17 else 23, art + 8, true)
		local t = words(f, "Text", s[3], if w.small then 13 else 18, 0, false)
		t.TextWrapped = true
		t.TextYAlignment = Enum.TextYAlignment.Top
		t.Position = UDim2.fromOffset(10, art + (if w.small then 32 else 42))
		t.Size = UDim2.new(1, -20, 1, -art - (if w.small then 36 else 48))
	end
	local t = words(w.body, "Keys", if Menus.touch then "The hand grabs, the weapon swings, the bolt is speed, purple is abilities. Hold the hand to let go." else "Grab: E     Swing: click     Boost: Q     Abilities: 1 to 4     Let go: hold E", if w.small then 14 elseif Menus.touch then 18 else 19, w.high - foot + 8, true)
	t.Size = UDim2.new(1, 0, 0, foot - 6)
end

---------------------------------------------------------------------------------------------------
-- The day's goals, and stars
---------------------------------------------------------------------------------------------------
local function hours(seconds: number): string
	local minutes = math.max(1, math.floor(seconds / 60))
	return if minutes >= 60 then minutes // 60 .. " h " .. minutes % 60 .. " min" else minutes .. " min"
end
-- The day's three all done: they shrink to a row, and what's after them has the page: the one it is now, how far
-- along, and what's a goal or two away.
local function overtime(w: Panel.Window, list: { Goals.Goal }, now: number)
	local gap = if w.small then 7 else 10
	local foot = if w.small then 58 else 84
	local row = if w.small then 38 else 54
	local cw = (w.wide - gap * 2) / 3
	for k, g in list do
		local f = card(w.body, "Goal" .. k, (k - 1) * (cw + gap), 0, cw, row, Palette.Lime, 2.5)
		Look.deep(f, Palette.Lime)
		local size = row - (if w.small then 6 else 10)
		local box = Look.box(f, "IconBox", UDim2.fromOffset(size, size), UDim2.new(0, 6, 0.5, 0))
		box.AnchorPoint = Vector2.new(0, 0.5)
		Hud.icon(box, g.icon)
		local t = words(f, "Pay", "Done!", if w.small then 16 else 22, 0, true)
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.Position = UDim2.fromOffset(size + 14, 0)
		t.Size = UDim2.new(1, -size - 18, 1, 0)
		Look.outline(t, 2)
	end
	local more = save.more
	local g = Goals.more(more, Menus.me)
	local swaps = Goals.swaps(more, now)
	local y, high = row + gap, w.high - row - foot - gap * 2
	local f = card(w.body, "More", 0, y, w.wide, high, Palette.Sky, 3)
	Look.deep(f, Palette.Sky)
	local art = math.min(high - (if w.small then 10 else 26), if w.small then 96 else 170)
	local box = Look.box(f, "IconBox", UDim2.fromOffset(art, art), UDim2.new(0, if w.small then 8 else 18, 0.5, 0))
	box.AnchorPoint = Vector2.new(0, 0.5)
	Hud.icon(box, g.icon)
	local left, right = art + (if w.small then 20 else 40), if w.small then 116 else 178
	local long = w.wide - left - right
	local mid = high / 2
	local function line(name: string, text: string, size: number, up: number, tone: Color3)
		local t = words(f, name, text, size, up, true, tone)
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.Position, t.Size = UDim2.fromOffset(left, up), UDim2.fromOffset(long, size + 8)
		Look.outline(t, 2)
	end
	line("Title", "Extra goal " .. Short.count(more.done + 1), if w.small then 14 else 19, mid - (if w.small then 44 else 72), Look.SOFT)
	line("Line", g.line, math.min(if w.small then 19 else 30, math.floor(long / (#g.line * 0.54))), mid - (if w.small then 26 else 46), Look.WHITE)
	local b = bar(f, "Bar", long - (if w.small then 66 else 100), if w.small then 14 else 22, g.did / g.most, Palette.Yellow)
	b.Position = UDim2.fromOffset(left, mid + (if w.small then 7 else 8))
	local n = words(f, "Count", g.did .. "/" .. g.most, if w.small then 15 else 22, 0, true)
	n.TextXAlignment = Enum.TextXAlignment.Left
	n.Position, n.Size = UDim2.fromOffset(left + long - (if w.small then 58 else 88), mid + (if w.small then 3 else 4)), UDim2.fromOffset(if w.small then 60 else 90, if w.small then 22 else 30)
	Look.outline(n, 2)
	local pay = words(f, "Pay", "+" .. Short.money(Goals.morePay(Menus.income)), if w.small then 20 else 30, 0, true, GREEN)
	pay.Position, pay.Size = UDim2.new(1, -right + 8, 0, mid - (if not swaps then (if w.small then 13 else 19) elseif w.small then 36 else 56)), UDim2.fromOffset(right - 16, if w.small then 26 else 38)
	Look.outline(pay, 2)
	-- (Not one they fancy: the next instead.)
	local sw, sh = right - (if w.small then 24 else 44), if w.small then 44 else 46
	local swap = Look.button(f, "Swap", UDim2.fromOffset(sw, sh), Palette.StoneDark, "Swap", if w.small then 15 else 21, function()
		Look.sound("click")
		Menus.ask("swap")
	end)
	swap.Position = UDim2.new(1, -right + (right - sw) / 2, 0, mid)
	swap.Visible = swaps
	-- What's coming, and how many more.
	local gift, togo = Goals.toGift(more.done)
	local colour = Look.rarity(gift)
	local c = card(w.body, "Gift", 0, w.high - foot, w.wide, foot, colour, 3)
	Look.shade(c, Palette.shade(colour, -0.5), Palette.shade(colour, -0.78))
	local egg = Look.box(c, "EggBox", UDim2.fromOffset(foot + 6, foot + 6), UDim2.new(0, 6, 0.5, -2))
	egg.AnchorPoint = Vector2.new(0, 0.5)
	Hud.eggIcon(egg, gift)
	for k, said in { { if togo == 1 then "Finish this one for " .. Short.one(gift) .. " cocoon" else togo .. " more goals for " .. Short.one(gift) .. " cocoon", if w.small then 17 else 24, Look.WHITE }, { "They never run out. Today's three come back in " .. hours(Goals.left(now)) .. ".", if w.small then 13 else 16, Look.SOFT } } :: { { any } } do
		local t = words(c, "Line" .. k, said[1], said[2], if k == 1 then foot / 2 - (if w.small then 22 else 32) else foot / 2 + (if w.small then 2 else 4), true, said[3])
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.Position += UDim2.fromOffset(foot + 20, 0)
		t.Size = UDim2.new(1, -foot - 34, 0, said[2] + 6)
		Look.outline(t, 2)
	end
end
local function today(w: Panel.Window)
	local now = Workspace:GetServerTimeNow()
	local list = Goals.list(save.goals, Menus.me, now)
	if Goals.over(save.goals, now) then
		overtime(w, list, now)
		return
	end
	local gap = if w.small then 7 else 10
	local foot = if w.small then 58 else 84
	local high = (w.high - foot - gap * #list) / #list
	local done = 0
	for k, g in list do
		done += if g.paid then 1 else 0
		local f = card(w.body, "Goal" .. k, 0, (k - 1) * (high + gap), w.wide, high, if g.paid then Palette.Lime else nil, if g.paid then 3.5 else nil)
		if g.paid then
			Look.deep(f, Palette.Lime)
		end
		local art = high - (if w.small then 6 else 12)
		local box = Look.box(f, "IconBox", UDim2.fromOffset(art, art), UDim2.new(0, 10, 0.5, 0))
		box.AnchorPoint = Vector2.new(0, 0.5)
		Hud.icon(box, g.icon)
		local left, right = art + 24, if w.small then 104 else 150
		local t = words(f, "Line", g.line, if w.small then 17 else 24, high / 2 - (if w.small then 22 else 32), true)
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.Position += UDim2.fromOffset(left, 0)
		t.Size = UDim2.new(1, -left - right, 0, t.TextSize + 6)
		local long = w.wide - left - right - (if w.small then 60 else 84)
		local b = bar(f, "Bar", long, if w.small then 13 else 17, g.did / g.most, if g.paid then Palette.Lime else Palette.Sky)
		b.Position = UDim2.fromOffset(left, high / 2 + (if w.small then 7 else 8))
		local n = words(f, "Count", g.did .. "/" .. g.most, if w.small then 14 else 18, high / 2 + (if w.small then 2 else 4), true, Look.LILAC)
		n.TextXAlignment = Enum.TextXAlignment.Left
		n.Position += UDim2.fromOffset(left + long + 10, 0)
		n.Size = UDim2.fromOffset(if w.small then 56 else 80, n.TextSize + 6)
		local pay = words(f, "Pay", if g.paid then "Done!" else "+" .. Short.money(Goals.pay(Menus.income)), if w.small then 18 else 25, 0, true, GREEN)
		pay.Position = UDim2.new(1, -right, 0, 0)
		pay.Size = UDim2.new(0, right - 14, 1, 0)
		pay.TextXAlignment = Enum.TextXAlignment.Right
	end
	-- All three: a cocoon.
	local gift = Config.Goals.gift
	local colour = Look.rarity(gift)
	local f = card(w.body, "Gift", 0, w.high - foot, w.wide, foot, colour, 3)
	Look.shade(f, Palette.shade(colour, -0.5), Palette.shade(colour, -0.78))
	local egg = Look.box(f, "EggBox", UDim2.fromOffset(foot + 6, foot + 6), UDim2.new(0, 6, 0.5, -2))
	egg.AnchorPoint = Vector2.new(0, 0.5)
	Hud.eggIcon(egg, gift)
	local all = done == #list
	for k, line in { { if all then "All three done! Your " .. gift .. " cocoon is at home." else "Do all three for a " .. gift .. " cocoon", if w.small then 17 else 24, Look.WHITE }, { "New goals in " .. hours(Goals.left(now)) .. ". Missing a day costs nothing.", if w.small then 13 else 16, Look.SOFT } } :: { { any } } do
		local t = words(f, "Line" .. k, line[1], line[2], if k == 1 then foot / 2 - (if w.small then 22 else 32) else foot / 2 + (if w.small then 2 else 4), true, line[3])
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.Position += UDim2.fromOffset(foot + 20, 0)
		t.Size = UDim2.new(1, -foot - 34, 0, line[2] + 6)
		Look.outline(t, 2)
	end
end

-- The Cocoon Road: a card for each thing there is to get on it, and one line under them all that fills up
-- as they go, with a notch in it for every step.
local function road(w: Panel.Window)
	local now = Workspace:GetServerTimeNow()
	local steps = Road.steps(save.walk, now)
	local small = w.small
	local head, foot, line = if small then 32 else 50, if small then 24 else 36, if small then 38 else 58
	local stops = Config.Road.stops
	local next_ = Road.next(steps)

	local count = Skin.text(w.body, "Count", if small then 20 else 30, "ExtraBold")
	count.TextXAlignment = Enum.TextXAlignment.Left
	count.Position, count.Size = UDim2.fromOffset(4, 0), UDim2.new(0.6, 0, 0, head - (if small then 6 else 10))
	count.Text = if next_ then steps .. " of " .. Road.LONG .. " steps" else "All " .. Road.LONG .. " steps done"
	local clock = Skin.text(w.body, "Left", if small then 14 else 18, "SemiBold", Look.SOFT)
	clock.TextXAlignment = Enum.TextXAlignment.Right
	clock.Position, clock.Size = UDim2.new(0.4, 0, 0, 0), UDim2.new(0.6, -4, 0, head - (if small then 6 else 10))
	clock.Text = "New road in " .. hours(Goals.left(now))
	local how = Skin.text(w.body, "Foot", if small then 14 else 18, "SemiBold", Look.SOFT)
	how.Position, how.Size = UDim2.fromOffset(0, w.high - foot + (if small then 2 else 6)), UDim2.new(1, 0, 0, foot - (if small then 2 else 6))
	how.Text = "Play a round: " .. Config.Road.round .. " step.  Win a cocoon: " .. Config.Road.round + Config.Road.win .. " steps."

	local gap = if small then 8 else 14
	local cw, ch = (w.wide - gap * (#stops - 1)) / #stops, w.high - head - foot - line
	local y = head + ch + line / 2 + (if small then 1 else 2)
	-- How far across a step is: each card has its own under the middle of it, and the rest are spread between.
	local function at(step: number): number
		local before, x = 0, 0
		for k, stop in stops do
			local middle = (k - 1) * (cw + gap) + cw / 2
			if step <= stop.at then
				return x + (middle - x) * (step - before) / (stop.at - before)
			end
			before, x = stop.at, middle
		end
		return x
	end
	local thick = if small then 6 else 8
	local track = Look.box(w.body, "Track", UDim2.fromOffset(at(Road.LONG), thick), UDim2.fromOffset(0, y - thick / 2), QUIET)
	Look.round(track, -1)
	local gone = Look.box(w.body, "Gone", UDim2.fromOffset(at(steps), thick), UDim2.fromOffset(0, y - thick / 2), Palette.Gold)
	gone.ZIndex, gone.Visible = 2, steps > 0
	Look.round(gone, -1)
	local big = {}
	for _, stop in stops do
		big[stop.at] = true
	end
	for k = 1, Road.LONG do
		local size = if big[k] then (if small then 26 else 38) else (if small then 12 else 16)
		local s = Look.box(w.body, "Step" .. k, UDim2.fromOffset(size, size), UDim2.fromOffset(at(k), y), if k <= steps then Palette.Gold else QUIET)
		s.AnchorPoint, s.ZIndex = Vector2.new(0.5, 0.5), 3
		Look.round(s, -1)
		Look.edge(s, Look.NIGHTEST, if small then 3 else 4)
		if big[k] then
			local n = Skin.text(s, "Number", if small then 14 else 18, "ExtraBold", if k <= steps then Look.NIGHTEST else Look.WHITE)
			n.Size, n.ZIndex, n.Text = UDim2.fromScale(1, 1), 4, tostring(k)
		end
	end
	for k, stop in stops do
		local been = stop.at <= steps
		local colour = if stop.cocoon then Look.rarity(stop.cocoon) else Palette.Gold
		local f = card(w.body, "Stop" .. stop.at, (k - 1) * (cw + gap), head, cw, ch, if stop == next_ then Look.WHITE else nil, if stop == next_ then (if small then 2.5 else 3) else nil)
		Look.shade(f, Look.NIGHT:Lerp(colour, if been then 0.04 else 0.2), Look.NIGHTEST)
		local size, under = if small then 15 else 21, if small then 13 else 16
		local what = Skin.text(f, "What", size, "ExtraBold", if been then Look.SOFT else Look.bright(colour))
		what.Position, what.Size = UDim2.new(0, 2, 1, -(size + under + (if small then 14 else 24))), UDim2.new(1, -4, 0, size + 4)
		what.Text = if stop.cocoon then stop.cocoon else Short.money(Road.pay(stop, Menus.income))
		local far = Skin.text(f, "Far", under, "SemiBold", if stop == next_ then Look.WHITE else Look.SOFT)
		far.Position, far.Size = UDim2.new(0, 2, 1, -(under + (if small then 8 else 14))), UDim2.new(1, -4, 0, under + 4)
		far.Text = if been then "Yours" elseif stop.at - steps == 1 then "1 step to go" else stop.at - steps .. " steps to go"
		local room = ch - size - under - (if small then 22 else 42)
		local art = math.min(room, cw * 0.8)
		local box = Look.box(f, "Art", UDim2.fromOffset(art, art), UDim2.fromOffset(cw / 2, (if small then 6 else 12) + room / 2))
		box.AnchorPoint = Vector2.new(0.5, 0.5)
		local drawn = (if stop.cocoon then Hud.eggIcon(box, stop.cocoon) else Hud.icon(box, "Coin")) :: any
		if been then
			drawn.ImageTransparency = 0.6
		end
	end
end

-- The presents: seven days to a card, the last of them twice as wide.
-- Set by Controllers/Home: whether Roblox would let this player ask for a message when they've been gone
-- a while, and asking it.
Menus.reminds = false
Menus.onRemind = function() end
local function presents(w: Panel.Window)
	local now, kept = Workspace:GetServerTimeNow(), save.presents
	local due, ticked = Presents.due(kept, now), Presents.ticked(kept, now)
	local gap = if w.small then 7 else 10
	local foot = if Menus.reminds then (if w.small then 48 else 62) else (if w.small then 24 else 34)
	local cw, ch = (w.wide - gap * 3) / 4, (w.high - foot - gap * 2) / 2
	for k, present in Config.Presents do
		local got, next_ = k <= ticked, k == ticked + 1
		local colour = if present.cocoon then Look.rarity(present.cocoon) else Palette.Gold
		local last = k == Presents.CARD
		local wide = if last then cw * 2 + gap else cw
		local f = card(w.body, "Day" .. k, ((k - 1) % 4) * (cw + gap), ((k - 1) // 4) * (ch + gap), wide, ch, if got then Palette.Lime elseif next_ then Palette.Yellow else nil, if got or next_ then 3.5 else nil)
		if got then
			Look.deep(f, Palette.Lime)
		elseif last then
			Look.shade(f, Palette.shade(colour, -0.5), Palette.shade(colour, -0.78))
		end
		local size = if w.small then 14 else 19
		words(f, "Day", if next_ then (if due then "Today" else "Tomorrow") else "Day " .. k, size, if w.small then 4 else 8, true, if next_ then Palette.Yellow else Look.WHITE)
		local name = words(f, "What", if got then "Yours!" elseif present.cocoon then present.cocoon .. " cocoon" else Short.money(Presents.pay(present, Menus.income)), size, ch - size - (if w.small then 10 else 16), true, if got then GREEN else Look.bright(colour))
		Look.outline(name, 2)
		local art = ch - (size + (if w.small then 10 else 16)) * 2
		local box = Look.box(f, "Art", UDim2.fromOffset(art, art), UDim2.fromScale(0.5, 0.5))
		box.AnchorPoint = Vector2.new(0.5, 0.5)
		if present.cocoon then
			Hud.eggIcon(box, present.cocoon)
		else
			Hud.icon(box, "Coin")
		end
	end
	local t = words(w.body, "Foot", "One a day, whenever you play. Miss a day and you lose nothing.", if w.small then 14 else 18, w.high - foot + (if w.small then 3 else 6), true, Look.SOFT)
	if Menus.reminds then
		local across, tall = if w.small then 236 else 330, if w.small then 44 else 54
		local b = Look.button(w.body, "Remind", UDim2.fromOffset(across, tall), Palette.Blue, "Remind me to collect", if w.small then 14.5 else 20, function()
			Menus.onRemind()
		end)
		b.AnchorPoint, b.Position = Vector2.new(1, 1), UDim2.new(1, 0, 0, w.high)
		t.Position, t.Size, t.TextXAlignment = UDim2.fromOffset(4, w.high - tall), UDim2.fromOffset(w.wide - across - 16, tall), Enum.TextXAlignment.Left
		wrap(t)
	end
end

-- The road of ten stars: the ones you have, the next one (big, and lit), and the ones still to come. Under it,
-- what the next one brings, and what it asks.
local KINDS: { { string } } = { { "speed", "Speed", "Boost" }, { "strength", "Strength", "Mighty" }, { "power", "Power", "Bat" }, { "grip", "Grip", "Grab" } }
local function stars(w: Panel.Window)
	local small = w.small
	local have, most = save.stars or 0, Config.Stars.most
	local price = Economy.starPrice(have)
	local lift = math.floor(Config.Stars.lift * 100 + 0.5)
	local now = math.floor((Economy.starLift(have) - 1) * 100 + 0.5)
	local rh = if small then 66 else 100
	local road = card(w.body, "Road", 0, 0, w.wide, rh)
	Look.shade(road, Look.NIGHT, Look.NIGHTEST)
	local far = if small then 42 else 56 -- the first and the last, from the ends of it
	local step = (w.wide - far * 2) / (most - 1)
	local line = Look.box(road, "Line", UDim2.fromOffset(w.wide - far * 2, if small then 6 else 8), UDim2.new(0, far, 0.5, 0), QUIET)
	line.AnchorPoint = Vector2.new(0, 0.5)
	Look.round(line, -1)
	-- (As far along to the next one as the training is.)
	local all, asks = Economy.trained(save.levels, have)
	local along = if have == 0 then 0 else (math.min(have, most) - 1 + (if price then all / asks else 0)) / (most - 1)
	local gone = Look.box(line, "Gone", UDim2.fromScale(math.clamp(along, 0, 1), 1), nil, Palette.Gold)
	Look.round(gone, -1)
	for k = 1, most do
		local next_ = k == have + 1
		local size = if next_ then rh - 6 elseif k <= have then rh * 0.64 else rh * 0.5
		local spot = Look.box(road, "Star" .. k, UDim2.fromOffset(size, size), UDim2.new(0, far + (k - 1) * step, 0.5, 0))
		spot.AnchorPoint = Vector2.new(0.5, 0.5)
		if next_ then
			local glow = Look.beams(spot, "Glow", size * 1.25, UDim2.fromScale(0.5, 0.5), Palette.Yellow, 6)
			glow.Rotation = 15
		end
		local art = Hud.icon(spot, "Star") :: any
		art.ZIndex = 2
		if k > have + 1 then
			-- (Still to come: only its shape.)
			art.ImageColor3 = Color3.new(0, 0, 0)
			art.ImageTransparency = 0.5
		end
		local n = words(spot, "Number", tostring(k), if next_ then (if small then 19 else 28) else (if small then 14 else 19), 0, true, if k > have + 1 then Look.LILAC else Look.WHITE)
		n.Size = UDim2.new(1, 0, 1, if next_ then 4 else 2)
		n.ZIndex = 3
		Look.outline(n, 2)
	end
	local title = if small then 19 else 26
	local top = rh + (if small then 6 else 14)
	if not price then
		local t = words(w.body, "Title", "Every star there is!", if small then 30 else 44, rh + (w.high - rh) * 0.28, true, Palette.Yellow)
		Look.outline(t, 3)
		words(w.body, "Lift", "Your pets earn +" .. now .. "%. Nobody goes higher.", if small then 17 else 24, t.Position.Y.Offset + t.TextSize + 12, true)
		return
	end
	local gap = if small then 14 else 22
	local half = (w.wide - gap) / 2
	local function heading(name: string, text: string, x: number, colour: Color3, note: string)
		local t = words(w.body, name, text, title, top, true, colour)
		t.Position, t.Size, t.TextXAlignment = UDim2.fromOffset(x, top), UDim2.fromOffset(half, title + 6), Enum.TextXAlignment.Left
		Look.outline(t, 2)
		local s = words(w.body, name .. "Note", note, if small then 14 else 18, top, true, Look.LILAC)
		s.Position, s.Size, s.TextXAlignment = UDim2.fromOffset(x, top + (if small then 3 else 4)), UDim2.fromOffset(half, title + 2), Enum.TextXAlignment.Right
	end
	heading("Brings", "Star " .. have + 1 .. " brings", 0, Palette.Yellow, if now > 0 then "Now: +" .. now .. "%" else "Your first one!")
	heading("Asks", "Train to level " .. Economy.starLevel(have), half + gap, Look.WHITE, "You keep it all")
	local y = top + title + (if small then 9 else 14)
	local bh = if small then 44 else 60
	local tall = w.high - bh - (if small then 9 else 16) - y
	-- What it brings: more from every pet, a cocoon, and at some of them something to wear.
	local gives: { { any } } = {}
	table.insert(gives, { "Lift", Palette.Lime, "+" .. lift .. "%", "from all pets, for good" } :: { any })
	table.insert(gives, { "Gift", Look.rarity(Config.Stars.gift), Config.Stars.gift, "a cocoon, right away" } :: { any })
	for name, s in Config.Styles do
		if s.stars == have + 1 then
			table.insert(gives, { "Wear", s.to, s.name, if s.kind == "trail" then "a trail to wear" else "an aura to wear", name } :: { any })
		end
	end
	local between = if small then 7 else 10
	local gw = (half - between * (#gives - 1)) / #gives
	local big, line_ = if small then 17 else 24, if small then 12.5 else 16
	for k, g in gives do
		local f = card(w.body, g[1], (k - 1) * (gw + between), y, gw, tall, Palette.shade(g[2], 0.25))
		Look.shade(f, Palette.shade(g[2], -0.12), Palette.shade(g[2], -0.5))
		local room = tall - big - line_ - (if small then 11 else 18)
		local art = Look.box(f, "Art", UDim2.fromOffset(if g[5] then gw - 12 else room, room), UDim2.new(0.5, 0, 0, if small then 2 else 6))
		art.AnchorPoint = Vector2.new(0.5, 0)
		if g[1] == "Lift" then
			Hud.icon(art, "Coin")
		elseif g[1] == "Gift" then
			Hud.eggIcon(art, g[3])
		else
			Dress.tile(art, g[5], gw - 12, room)
		end
		local t = words(f, "What", g[3], big, tall - big - line_ - (if small then 9 else 14), true)
		t.ZIndex = 3
		Look.outline(t, 2)
		local s = words(f, "Line", g[4], line_, tall - line_ - (if small then 6 else 9))
		s.ZIndex = 3
	end
	-- What it asks: a level on each of the four machines.
	local need = Economy.starLevel(have)
	local cw, ch = (half - between) / 2, (tall - between) / 2
	for k, kind in KINDS do
		local level = save.levels[kind[1]]
		local done = level >= need
		local f = card(w.body, "Kind" .. k, half + gap + ((k - 1) % 2) * (cw + between), y + ((k - 1) // 2) * (ch + between), cw, ch, if done then Palette.Lime else nil)
		if done then
			Look.deep(f, Palette.Lime)
		end
		local art = math.min(ch - 8, if small then 40 else 50)
		local box = Look.box(f, "IconBox", UDim2.fromOffset(art, art), UDim2.new(0, if small then 5 else 7, 0.5, 0))
		box.AnchorPoint = Vector2.new(0, 0.5)
		Hud.icon(box, kind[3])
		local left = art + (if small then 11 else 14)
		local room, size = cw - left - (if small then 9 else 11), if small then 14.5 else 17
		local t = words(f, "What", kind[2], size, ch / 2 - size - (if small then 3 else 5), true)
		t.Position, t.Size, t.TextXAlignment = UDim2.fromOffset(left, t.Position.Y.Offset), UDim2.fromOffset(room, size + 4), Enum.TextXAlignment.Left
		local n = words(f, "Count", if done then "Done" else level .. "/" .. need, size, 0, true, if done then Look.WHITE else Look.LILAC)
		n.Position, n.Size, n.TextXAlignment = t.Position, t.Size, Enum.TextXAlignment.Right
		local b = bar(f, "Bar", room, if small then 10 else 14, level / need, if done then Palette.Lime else Palette.Sky)
		b.Position = UDim2.fromOffset(left, ch / 2 + (if small then 5 else 7))
	end
	local ready = all >= asks
	local rich = save.money >= price
	local b, does = Look.button(w.body, "Evolve", UDim2.fromOffset(w.wide, bh), if ready and rich then Palette.Gold else Palette.StoneDark, if ready then "Evolve  " .. Short.money(price) else string.format("Training: %d of %d levels", all, asks), if small then 19 else 26, function()
		if not ready then
			Look.sound("nope")
		else
			Menus.ask("evolve")
		end
	end)
	if ready and not rich then
		does.Text = string.format("Evolve: %s / %s", Short.money(save.money), Short.money(price))
	end
	b.Position = UDim2.fromOffset(0, w.high - bh)
end

-- The awards: three across, the ones still to do first. (More than fit: it scrolls.)
local function awards(w: Panel.Window)
	local list, done = {}, 0
	for k, a in Awards.list do
		local had = (save.awards or {})[a.id] == true
		done += if had then 1 else 0
		table.insert(list, { a = a, at = k + (if had then 1000 else 0), had = had, did = if had then a.most else Awards.done(save, a.id) })
	end
	table.sort(list, function(x, y)
		return x.at < y.at
	end)
	local foot, gap = if w.small then 24 else 34, if w.small then 7 else 10
	local tall = w.high - foot
	local high = if w.small then 84 else 118
	local rows = math.ceil(#list / 3)
	local needs = rows * (high + gap)
	local on = Instance.new("ScrollingFrame")
	on.Name = "Shelf"
	on.BackgroundTransparency = 1
	on.BorderSizePixel = 0
	on.Position = UDim2.fromOffset(-4, -4)
	on.Size = UDim2.fromOffset(w.wide + 8, tall + 4)
	on.CanvasSize = UDim2.fromOffset(0, needs + 4)
	on.ScrollingDirection = Enum.ScrollingDirection.Y
	on.ScrollBarThickness = 5
	on.ScrollBarImageColor3 = Look.LILAC
	on.Parent = w.body
	local cw = (w.wide - 6 - gap * 2) / 3
	for k, x in list do
		local a = x.a
		local f = card(on, a.id, 4 + ((k - 1) % 3) * (cw + gap), 4 + ((k - 1) // 3) * (high + gap), cw, high, if x.had then Palette.Gold else nil, if x.had then 3 else nil)
		if x.had then
			Look.shade(f, Palette.shade(Palette.Gold, -0.45), Palette.shade(Palette.Gold, -0.75))
		end
		local art = if w.small then 44 else 66
		local box = Look.box(f, "IconBox", UDim2.fromOffset(art, art), UDim2.fromOffset(if w.small then 4 else 8, if w.small then 4 else 8))
		Hud.icon(box, a.icon)
		local left = art + (if w.small then 10 else 18)
		local room = cw - left - 8
		local name = words(f, "Name", a.name, math.min(if w.small then 16 else 21, math.floor(room / (#a.name * 0.54))), if w.small then 4 else 9, true, if x.had then Palette.Yellow else Look.WHITE)
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.Position += UDim2.fromOffset(left, 0)
		name.Size = UDim2.fromOffset(room, if w.small then 20 else 26)
		local line = words(f, "Line", a.line, if w.small then 13 else 15, 0, false, Look.LILAC)
		line.TextWrapped = true
		line.TextXAlignment = Enum.TextXAlignment.Left
		line.TextYAlignment = Enum.TextYAlignment.Top
		line.Position = UDim2.fromOffset(left, if w.small then 23 else 36)
		line.Size = UDim2.fromOffset(room, if w.small then 32 else 40)
		local y = high - (if w.small then 24 else 32)
		if x.had then
			local t = words(f, "Done", "Done!", if w.small then 15 else 19, y, true, GREEN)
			t.Size = UDim2.new(1, 0, 0, if w.small then 20 else 24)
		else
			local n = if w.small then 52 else 72
			local b = bar(f, "Bar", cw - n - 20, if w.small then 11 else 14, x.did / a.most, Palette.Sky)
			b.Position = UDim2.fromOffset(10, y + (if w.small then 5 else 6))
			local t = words(f, "Count", x.did .. "/" .. a.most, if w.small then 13 else 17, y, true, Look.WHITE)
			t.TextXAlignment = Enum.TextXAlignment.Right
			t.Position = UDim2.fromOffset(cw - n - 8, y)
			t.Size = UDim2.fromOffset(n, if w.small then 20 else 24)
		end
	end
	words(w.body, "Foot", string.format("%d of %d done. Each one pays %s, once.", done, #list, Short.money(Awards.pay(Menus.income))), if w.small then 14 else 18, w.high - foot + (if w.small then 4 else 8), true, Look.SOFT)
end

-- What can be different about a round and how often, or what can happen in the middle of one and where:
-- six cards at most, three across, and a line under them.
type Said = { order: number, name: string, line: string, icon: string, tag: string? }
local function sixes(w: Panel.Window, list: { Said }, under: string)
	table.sort(list, function(a, b)
		return a.order < b.order or (a.order == b.order and a.name < b.name)
	end)
	local gap = 10
	local foot = if w.small then 28 else 44
	local cw, ch = (w.wide - gap * 2) / 3, (w.high - foot - gap) / 2
	for k, x in list do
		-- (Two in the second row stand in the middle of it.)
		local row = (k - 1) // 3
		local aside = (3 - math.min(3, #list - row * 3)) * (cw + gap) / 2
		local f = card(w.body, "Twist" .. k, ((k - 1) % 3) * (cw + gap) + aside, row * (ch + gap), cw, ch)
		local art = if w.small then 46 else 84
		local box = Look.box(f, "IconBox", UDim2.fromOffset(art, art), UDim2.new(0.5, 0, 0, if w.small then 2 else 4))
		box.AnchorPoint = Vector2.new(0.5, 0)
		Hud.icon(box, x.icon)
		words(f, "Title", x.name, if w.small then 16 else 21, art + 2, true)
		local t = words(f, "Text", x.line, if w.small then 13 else 15, 0, false)
		t.TextWrapped = true
		t.TextYAlignment = Enum.TextYAlignment.Top
		t.Position = UDim2.fromOffset(8, art + (if w.small then 22 else 30))
		t.Size = UDim2.new(1, -16, 0, if w.small then 30 else 38)
		if x.tag then
			local tag = words(f, "Odds", x.tag, if w.small then 13 else 17, 0, true, Palette.Yellow)
			tag.AnchorPoint = Vector2.new(1, 0)
			tag.Position = UDim2.new(1, -10, 0, if w.small then 5 else 8)
			tag.Size = UDim2.fromOffset(if w.small then 74 else 104, 20)
			tag.TextXAlignment = Enum.TextXAlignment.Right
		end
	end
	local t = words(w.body, "Plain", under, if w.small then 13 else 17, w.high - foot + (if w.small then 5 else 12), true)
	t.Size = UDim2.new(1, 0, 0, foot - 12)
end
local function twists(w: Panel.Window)
	local list: { Said } = {}
	local plain = 100
	for _, x in Config.Twists do
		table.insert(list, { order = x.order, name = x.name, line = x.line, icon = x.icon, tag = x.chance .. "%" })
		plain -= x.chance
	end
	sixes(w, list, plain .. "% of rounds are plain. The same twist never comes twice running.")
end
local function surprises(w: Panel.Window)
	local list: { Said } = {}
	for _, x in Config.Surprises do
		table.insert(list, { order = x.order, name = x.name, line = x.line, icon = x.icon, tag = x.map })
	end
	-- (Never in a round with a late cocoon to go for.)
	local late = 0
	for _, x in Config.Twists do
		late += if x.at then x.chance else 0
	end
	sixes(w, list, "One turns up near half time in about " .. math.floor(Config.Surprise.chance * (1 - late / 100) + 0.5) .. "% of rounds, once you know the game.")
end

local function settings(w: Panel.Window)
	local s = save.settings
	-- (Where there's no room for four of them, what's only on or off goes side by side along the bottom.)
	local tight = w.high < 246
	local high = math.min(if w.small then 74 else 92, if tight then (w.high - 20) / 3 else (w.high - 30) / 4)
	local function row(k: number, name: string, about: string?): Frame
		local half = (w.wide - 10) / 2
		local f = if about then card(w.body, name, 0, (k - 1) * (high + 10), w.wide, high) else card(w.body, name, (k - 3) * (half + 10), 2 * (high + 10), half, high)
		local t = words(f, "Name", name, if not about then 16 elseif w.small then 19 else 25, if about then high / 2 - (if w.small then 22 else 30) else high / 2 - 12, true)
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.Position += UDim2.fromOffset(if about then 16 else 10, 0)
		if not about then
			return f
		end
		local a = words(f, "About", about, if w.small then 13 else 16, high / 2 + 2, false, Look.LILAC)
		a.TextXAlignment = Enum.TextXAlignment.Left
		a.Position += UDim2.fromOffset(16, 0)
		return f
	end
	local size = 44
	for k, n in { { "Music", "music", "Lively in the arena, easy at home" }, { "Sounds", "sounds", "Hits, buttons, cocoons opening" } } do
		local f = row(k, n[1], n[3])
		-- (Six steps: off, then five bars.)
		for step = 0, 5 do
			local value = step / 5
			local on = s[n[2]] >= value - 0.05 and (step > 0 or s[n[2]] < 0.05)
			local b = Look.button(f, "Step" .. step, UDim2.fromOffset(size, size), if step == 0 then (if on then Palette.Red else Palette.StoneDark) elseif on then Palette.Lime else QUIET, if step == 0 then "Off" else "", if w.small then 13 else 15, function()
				s[n[2]] = value
				Menus.onSetting(s)
				Menus.ask("setting", { [n[2]] = value })
				Menus.draw(true)
			end)
			b.Position = UDim2.new(1, -16 - (6 - step) * (size + 6) + 6, 0.5, -size / 2)
		end
	end
	for k, n in {
		{ "Orin's tips", "tips", "What he says when you haven't asked", "Tips" },
		{ "Calm effects", "calm", "No screen shake, fewer sparks", "Calm" },
	} do
		local f = row(k + 2, n[1], if tight then nil else n[3])
		local long, on = if tight then 64 else size * 3, s[n[2]] ~= false
		local b = Look.button(f, n[4], UDim2.fromOffset(long, size), if on then Palette.Lime else Palette.StoneDark, if on then "On" else "Off", if w.small then 17 else 22, function()
			s[n[2]] = not on
			Menus.onSetting(s)
			Menus.ask("setting", { [n[2]] = s[n[2]] })
			Menus.draw(true)
		end)
		b.Position = UDim2.new(1, -(if tight then 8 else 16) - long, 0.5, -size / 2)
	end
end

---------------------------------------------------------------------------------------------------
local MENUS: { [string]: { title: string, icon: string, high: number?, across: number?, spends: boolean?, draw: (w: Panel.Window) -> (), of: () -> string } } = {
	Pets = {
		title = "Pets",
		icon = "Paw",
		spends = true,
		across = 960,
		draw = function(w)
			tabs(w, { { "Mine", "My pets" }, { "Trade", "Trade up" }, { "Book", "Pet book" }, { "Sizes", "Sizes" }, { "Special", "Event pets" } })
			if tab == "Trade" then
				trade(w)
			elseif tab == "Book" then
				book(w)
			elseif tab == "Sizes" then
				LuckMenu.sizes(w, save)
			elseif tab == "Special" then
				special(w)
			else
				mine(w)
			end
		end,
		of = function()
			local bits = { tab, page, chosen, save.spaces, tostring((Economy.spacePrice(save.spaces) or 1e99) <= save.money) } :: { any }
			table.insert(bits, save.buddy or 0)
			table.insert(bits, (Party.running("luck", Workspace:GetServerTimeNow())))
			for _, p in save.pets do
				table.insert(bits, p.uid .. "/" .. p.level .. "/" .. tostring((Economy.petPrice(p) or 1e99) <= save.money))
			end
			return table.concat(bits, " ")
		end,
	},
	Calendar = {
		title = "What's on",
		icon = "Gift",
		high = 560,
		draw = function(w)
			tabs(w, { { "Mine", "Now" }, { "Year", "All year" } })
			Calendar.draw(w, tab, save, Workspace:GetServerTimeNow())
		end,
		of = function()
			local running, chance = Seasons.running(Workspace:GetServerTimeNow())
			local r = save.seasons[running.key]
			return tab .. running.key .. chance .. (if r then r.won .. "/" .. r.got else "")
		end,
	},
	Codes = {
		title = "Codes",
		icon = "Gift",
		high = 470,
		draw = function(w)
			Calendar.codes(w)
		end,
		of = function()
			return "codes" .. Calendar.answers() -- (nothing else redraws it: somebody may be typing)
		end,
	},
	Weapons = {
		title = "Weapons",
		icon = "Bat",
		high = 480,
		spends = true,
		draw = weapons,
		of = function()
			local bits = { save.weapon, tab, save.trying, asking or "" }
			for name, x in Config.Weapons do
				table.insert(bits, name .. tostring(save.weapons[name]) .. tostring(save.money >= x.price))
			end
			table.sort(bits)
			return table.concat(bits, " ")
		end,
	},
	Shop = {
		title = "Robux shop",
		icon = "Gem",
		high = 484,
		across = 1200, -- (five posters side by side, and their pictures as big as there's room for)
		draw = shop,
		of = function()
			local bits = { tab, save.weapon, table.concat(save.slots, " "), save.trail, save.aura, save.extra, tostring(save.pack), Seasons.running(Workspace:GetServerTimeNow()).key } :: { any }
			for _, item in Products.list do
				table.insert(bits, cost(item))
				local name = item.gives or ""
				table.insert(bits, tostring(save.weapons[name] or save.abilities[name] or save.styles[name]))
			end
			for name, x in Config.Styles do
				if x.premium and x.season and save.styles[name] then
					table.insert(bits, name)
				end
			end
			table.sort(bits, function(a, b)
				return tostring(a) < tostring(b)
			end)
			return tab .. table.concat(bits, " ") .. table.concat(save.slots, " ") .. save.trail .. save.weapon .. " " .. save.trying .. " " .. (asking or "") .. LuckMenu.key(save)
		end,
	},
	Luck = {
		title = "Luck",
		icon = "Star",
		high = 500,
		across = 1000,
		draw = function(w)
			LuckMenu.boosters(w, save)
		end,
		of = function()
			return LuckMenu.key(save)
		end,
	},
	Abilities = {
		title = "Abilities",
		icon = "Boost",
		spends = true,
		high = 500,
		draw = abilities,
		of = function()
			local bits = { table.concat(save.slots, " "), tab, save.trying, asking or "" }
			for name, x in Config.Abilities do
				table.insert(bits, name .. tostring(save.abilities[name]) .. tostring(save.money >= x.price))
			end
			return table.concat(bits, " ")
		end,
	},
	Style = {
		title = "Style",
		icon = "Hat",
		spends = true,
		high = 520,
		draw = styles,
		of = function()
			local bits = { tab, page, save.trail, save.aura, save.wings, save.crown, save.sidekick or "", save.won } :: { any }
			for name, x in Config.Styles do
				table.insert(bits, name .. tostring(save.styles[name]) .. tostring(save.money >= x.price) .. (if x.premium then cost(seller(name) :: Products.Item) else ""))
			end
			return table.concat(bits, " ")
		end,
	},
	Vespera = {
		title = "The Monarch's Domain",
		icon = "Butterfly",
		high = 560,
		draw = function(w)
			tabs(w, { { "Mine", "Battle" }, { "Dust", "Moondust" } })
			GateMenu.draw(w, tab, save, ReplicatedStorage.Vespera)
		end,
		of = function()
			return GateMenu.of(tab, save, ReplicatedStorage.Vespera)
		end,
	},
	Goals = {
		title = "Goals",
		icon = "Target",
		spends = true,
		high = 500,
		draw = function(w)
			tabs(w, { { "Mine", "Today" }, { "Road", "Road" }, { "Presents", "Presents" }, { "Awards", "Awards" }, { "Stars", "Stars" } })
			if tab == "Road" then
				road(w)
			elseif tab == "Stars" then
				stars(w)
			elseif tab == "Awards" then
				awards(w)
			elseif tab == "Presents" then
				presents(w)
			else
				today(w)
			end
		end,
		of = function()
			local bits = { tab, tostring(save.stars), tostring(math.floor(Goals.left(Workspace:GetServerTimeNow()) / 60)), save.presents.day .. " " .. save.presents.got, tostring(Road.steps(save.walk, Workspace:GetServerTimeNow())) }
			for _, g in Goals.list(save.goals, Menus.me, Workspace:GetServerTimeNow()) do
				table.insert(bits, g.kind .. g.did .. tostring(g.paid))
			end
			for _, a in Awards.list do
				table.insert(bits, tostring((save.awards or {})[a.id]) .. Awards.done(save, a.id))
			end
			for _, kind in KINDS do
				table.insert(bits, tostring(save.levels[kind[1]]))
			end
			table.insert(bits, tostring(save.money >= (Economy.starPrice(save.stars or 0) or 0)))
			return table.concat(bits, " ")
		end,
	},
	Owner = { title = "Owner  -  " .. Config.Update, icon = "Crown", draw = OwnerPanel.draw, of = OwnerPanel.of },
	Guide = { title = "How to play", icon = "Star", high = 470, draw = function(w)
		tabs(w, { { "Mine", "The game" }, { "Twists", "Twists" }, { "Surprises", "Surprises" } })
		if tab == "Twists" then
			twists(w)
		elseif tab == "Surprises" then
			surprises(w)
		else
			guide(w)
		end
	end, of = function()
		return tab
	end },
	Settings = { title = "Settings", icon = "Cog", high = 500, draw = settings, of = function()
		local s = save.settings
		return s.music .. " " .. s.sounds .. " " .. tostring(s.calm) .. " " .. tostring(s.tips)
	end },
}

Menus.draw = function(anyway: boolean?)
	local w = window
	local menu = w and MENUS[w.name]
	if not w or not menu or not save or Panel.current() ~= w.name then
		return
	end
	local now = menu.of()
	if now == drawn and not anyway then
		return
	end
	drawn = now
	w.body:ClearAllChildren()
	for _, c in w.head:GetChildren() do
		if string.sub(c.Name, 1, 3) == "Tab" then
			c:Destroy()
		end
	end
	menu.draw(w)
	if menu.spends then
		purse(w)
	end
end

local LOOKED: { [string]: boolean } = { Shop = true, Weapons = true, Abilities = true, Style = true }
function Menus.open(name: string)
	local menu = MENUS[name]
	if not menu or not save then
		return
	end
	if Panel.current() == name then
		Panel.close()
		return
	end
	tab, page, rolled = "Mine", 1, 0
	if name == "Shop" and deals() then
		tab = "Deals"
	end
	bookKind, freshOn = "", ""
	table.clear(picked) -- (what they have on is what's up)
	window = Panel.show(name, menu.title, menu.icon, menu.high, menu.across)
	Menus.draw(true)
	if LOOKED[name] then
		Menus.ask("looked", name) -- (counted for the owner: Services/Track)
	end
end

-- The same menu again, on the same page, after the screen has been put up afresh.
function Menus.again(name: string)
	local menu = MENUS[name]
	if menu and save then
		window = Panel.show(name, menu.title, menu.icon, menu.high, menu.across)
		Menus.draw(true)
	end
end

-- Shows this one (a weapon, a style...) as the one that's picked, on the page that's open.
function Menus.choose(name: string)
	local w = window
	if w then
		picked[w.name .. tab] = name
		Menus.draw(true)
	end
end

-- Shows this pet as the one that's picked.
function Menus.pick(uid: number)
	chosen = uid
	Menus.draw(true)
end

function Menus.tab(name: string)
	tab, rolled = name, 0
	Menus.draw(true)
end

function Menus.set(new: any)
	save = new
	if asking and (new.trying == asking or new.tries[asking]) then
		asking = nil -- (it's theirs: the server says so itself from here on)
	end
	if not looked then
		-- (What they'd found before today isn't news.)
		local had: { [string]: boolean } = {}
		for id in new.found do
			had[id] = true
		end
		looked = had
	end
	Menus.draw()
	local bag = window and Panel.current() == window.name and window.head:FindFirstChild("TabPurse")
	if bag then
		(bag :: any).Amount.Text = Short.money(new.money)
	end
end

return Menus
