--!strict
-- The menus: your pets (and the book of every pet, with the odds), the weapon rack, how to play, and
-- settings. Each is drawn from what the server last said about you, and redrawn when that changes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Party = require(ReplicatedStorage.Shared.Party)
local Pet = require(ReplicatedStorage.Shared.Models.Pet)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Products = require(ReplicatedStorage.Shared.Products)
local Seasons = require(ReplicatedStorage.Shared.Seasons)
local Short = require(ReplicatedStorage.Shared.Short)
local Style = require(ReplicatedStorage.Shared.Models.Style)
local Calendar = require(script.Parent.Calendar)
local GateMenu = require(script.Parent.GateMenu)
local Goals = require(ReplicatedStorage.Shared.Goals)
local Hud = require(script.Parent.Hud)
local Look = require(script.Parent.Look)
local OwnerPanel = require(script.Parent.OwnerPanel)
local Panel = require(script.Parent.Panel)

local E = Config.Economy
local Menus = {}

-- Set by Controllers/Home: asks the server for something.
Menus.ask = function(_what: string, _about: any) end
-- Set by Controllers/Home: a setting was changed (it takes effect at once).
Menus.onSetting = function(_settings: any) end
Menus.touch = false -- no keyboard
Menus.owner = false -- theirs is the game: what isn't on sale yet is shown to them (set by Controllers/Home)
Menus.me = 0 -- this player's UserId, and what their pets earn a second (set by Controllers/Home)
Menus.income = 0
-- Draws the open menu again if what it shows has changed (or `anyway`). (Filled in below.)
Menus.draw = function(_anyway: boolean?) end

local save: any = nil
local window: Panel.Window? = nil
local drawn = "" -- what the open menu was last drawn from
local tab, page, chosen = "Mine", 1, 0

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
local function pet(parent: Instance, id: string, dark: boolean?, finish: string?): ViewportFrame
	local v = Look.model(parent, "Pet", function(world)
		Pet.build(id, CFrame.new(), world, finish)
	end, Vector3.new(-2.6, 2.7, -9.4), Vector3.new(0, 1.85, 0), LENS)
	local from = view(id .. (finish or ""), v)
	local camera = v:FindFirstChildOfClass("Camera") :: Camera
	camera.CFrame = CFrame.lookAt(from.at + Vector3.new(-2.6, 0.85, -9.4) * from.back, from.at)
	if dark then
		v.ImageColor3 = Color3.new(0, 0, 0)
		v.ImageTransparency = 0.45
	end
	return v
end
Menus.pet = pet

local function card(parent: Instance, name: string, x: number, y: number, w: number, h: number, edge: Color3?, thick: number?): (Frame, UIStroke)
	local f = Look.box(parent, name, UDim2.fromOffset(w, h), UDim2.fromOffset(x, y), Look.WHITE)
	Look.round(f, 14)
	return f, Look.edge(f, edge or Color3.fromRGB(190, 196, 214), thick or 2.5)
end
local function words(parent: Instance, name: string, text: string, size: number, y: number, show: boolean?, colour: Color3?): TextLabel
	local t = Look.text(parent, name, size, show, colour or Look.INK)
	t.Text = text
	t.Position = UDim2.fromOffset(0, y)
	return t
end

---------------------------------------------------------------------------------------------------
-- Pets
---------------------------------------------------------------------------------------------------
local QUIET = Color3.fromRGB(104, 94, 152) -- a page of a menu that isn't the one you're on
local function tabs(w: Panel.Window, names: { { string } })
	local wide, high = if w.small then 108 else 142, Panel.key(w.small)
	for k, n in names do
		local b = Look.button(w.head, "Tab" .. n[1], UDim2.fromOffset(wide, high), if tab == n[1] then Palette.Yellow else QUIET, n[2], if w.small then 15 else 19, function()
			tab, page = n[1], 1
			Menus.draw(true)
		end)
		b.AnchorPoint = Vector2.new(1, 0.5)
		b.Position = UDim2.new(1, -(if w.small then 60 else 66) - (#names - k) * (wide + 8), 0.5, -2)
	end
end

-- What they have to spend, beside the pages: the window covers it on the screen behind.
local function purse(w: Panel.Window)
	local pages = 0
	for _, c in w.head:GetChildren() do
		pages += if c:IsA("TextButton") and string.sub(c.Name, 1, 3) == "Tab" then 1 else 0
	end
	local wide, high = if w.small then 98 else 130, if w.small then 32 else 38
	local f = Look.box(w.head, "TabPurse", UDim2.fromOffset(wide, high), UDim2.new(1, -(if w.small then 62 else 70) - pages * (if w.small then 116 else 150), 0.5, -2), Look.INK, 0.25)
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
			-- (A plain card for a plain pet; the rare ones stand on a dark one, where their light shows.)
			if Pets.show(p.id, p.finish) >= 1 then
				Look.shade(b, Palette.shade(rarity, -0.55), Palette.shade(rarity, -0.86))
			else
				Look.shade(b, Look.WHITE, Palette.shade(rarity, 0.62))
			end
			Look.edge(b, if current and p.uid == current.uid then Look.INK else rarity, if current and p.uid == current.uid then 4 else 2.5)
			pet(Look.box(b, "Art", UDim2.new(1, 0, 1, if w.small then -10 else -14), nil), p.id, false, p.finish)
			local t = words(b, "Earns", Short.money(Economy.petIncome(p)) .. "/s", if w.small then 14 else 17, 0, true, Look.WHITE)
			t.AnchorPoint = Vector2.new(0, 1)
			t.Position = UDim2.new(0, 0, 1, -3)
			Look.outline(t, 2)
			if p.level > 1 then
				local l = words(b, "Level", "Lv " .. p.level, if w.small then 13 else 14, 2, true, Palette.Yellow)
				l.Size = UDim2.fromOffset(40, 18)
				Look.outline(l, 2)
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
				local t = words(e, "Free", "Win a cocoon", if w.small then 13 else 14, 0, true, Look.FADED)
				t.Size = UDim2.fromScale(1, 1)
			end
		end
	end
	-- Under the grid: room on the stand, and pages.
	local y = w.high - foot + 6
	local room = words(w.body, "Room", string.format("Stands: %d of %d", math.min(#list, save.spaces), save.spaces), if w.small then 14 else 18, y, true, Look.INK)
	room.TextXAlignment = Enum.TextXAlignment.Left
	room.Size = UDim2.fromOffset(150, foot - 6)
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
		local t = words(d, "None", "Your first pet is in the cocoon in your base.", if w.small then 14 else 17, w.high * 0.6, false, Look.FADED)
		t.TextWrapped = true
		t.TextTruncate = Enum.TextTruncate.None
		t.Size = UDim2.new(1, -20, 0, 60)
		t.Position = UDim2.fromOffset(10, w.high * 0.6)
		return
	end
	local about = Pets.byId[current.id]
	local colour = Look.rarity(about.rarity)
	rim.Color = colour
	local artHigh = w.high - (if w.small then 164 else 226)
	if Pets.show(current.id, current.finish) >= 1 then
		local back = Look.box(d, "Night", UDim2.fromOffset(side, artHigh + 2), nil, Look.WHITE)
		Look.round(back, 14)
		Look.shade(back, Palette.shade(colour, -0.6), Palette.shade(colour, -0.88))
	else
		Look.shade(d, Palette.shade(colour, 0.6), Look.WHITE)
	end
	pet(Look.box(d, "Art", UDim2.fromOffset(side, artHigh), UDim2.fromOffset(0, 4)), current.id, false, current.finish)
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
				local line = (d :: any).Income
				line.Text = Config.Fuse .. " become 1 " .. Pets.title(current.id, finer)
				line.TextSize = math.min(line.TextSize, math.floor((side - 12) / (#line.Text * 0.54)))
				line.TextColor3 = Palette.shade(Palette.Gold, -0.4)
				-- (Said before it's done: one fine pet can earn less than three plain ones, if there's room for all three.)
				local level, before = current.level, Economy.petIncome(current)
				for k, other in Economy.twins(save.pets, current) do
					if k < Config.Fuse then
						level = math.max(level, other.level)
						before += Economy.petIncome(other)
					end
				end
				local after = Economy.petIncome({ uid = current.uid, id = current.id, level = level, finish = finer } :: any)
				local sums = (d :: any).Rarity
				sums.Text = Config.Fuse .. " earn " .. Short.money(before) .. "/s, it earns " .. Short.money(after) .. "/s"
				sums.TextSize = math.min(sums.TextSize, math.floor((side - 12) / (#sums.Text * 0.52)))
			end
		end)
		fuse.AnchorPoint = Vector2.new(1, 0)
		fuse.Position = UDim2.new(1, -8, 0, 8)
	end
	local title = Pets.title(current.id, current.finish)
	words(d, "Name", title, math.min(if w.small then 18 else 24, math.floor((side - 12) / (#title * 0.54))), artHigh, true)
	words(d, "Rarity", Pets.tier(about.rarity) .. "  ·  Level " .. current.level .. " of " .. E.petLevels, if w.small then 13 else 16, artHigh + (if w.small then 21 else 29), true, Palette.shade(colour, -0.3))
	words(d, "Income", Short.money(Economy.petIncome(current)) .. " a second", if w.small then 16 else 20, artHigh + (if w.small then 38 else 52), true, Color3.fromRGB(40, 140, 60))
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
local function book(w: Panel.Window)
	-- One column to a rarity: how often it turns up, how long it takes, and what's inside.
	local order = {}
	for name, r in Config.Rarities do
		if not r.season and not r.event then
			order[r.order] = name
		end
	end
	local gap = if w.small then 6 else 8
	local cw = (w.wide - gap * (#order - 1)) / #order
	local top = if w.small then 90 else 144
	for k, rarity in order do
		local r = Config.Rarities[rarity]
		local colour = Look.rarity(rarity)
		local f = card(w.body, rarity, (k - 1) * (cw + gap), 0, cw, w.high, colour)
		Look.shade(f, Palette.shade(colour, 0.55), Look.WHITE)
		local egg = Look.box(f, "EggBox", UDim2.fromOffset(if w.small then 44 else 78, if w.small then 44 else 78), UDim2.new(0.5, 0, 0, if w.small then 0 else 2))
		egg.AnchorPoint = Vector2.new(0.5, 0)
		Hud.eggIcon(egg, rarity)
		words(f, "Rarity", rarity, if w.small then 14 else 19, if w.small then 42 else 80, true, Palette.shade(colour, -0.42))
		words(f, "Chance", "1 in " .. Short.count(Pets.cocoonIn(rarity)) .. (if w.small then "" else " cocoons"), if w.small then 13 else 13, if w.small then 58 else 102, false, Look.INK)
		words(f, "Time", "opens in " .. Short.time(r.open), if w.small then 13 else 13, if w.small then 72 else 119, false, Look.FADED)
		local ch = (w.high - top - 6) / 3
		for n, o in Economy.odds(rarity) do
			local known = save.found[o.id] ~= nil
			local row = Look.box(f, "Pet" .. n, UDim2.fromOffset(cw - 10, ch - 4), UDim2.fromOffset(5, top + (n - 1) * ch), Palette.shade(colour, 0.75))
			Look.round(row, 10)
			pet(Look.box(row, "Art", UDim2.new(1, 0, 1, if w.small then -10 else -30)), o.id, not known)
			if not w.small then
				words(row, "Name", if known then Pets.byId[o.id].name else "???", 13, ch - 38, true)
			end
			local t = words(row, "Odds", string.format("%d%% inside", math.floor(o.chance * 100 + 0.5)), if w.small then 13 else 13, ch - (if w.small then 20 else 22), true, Palette.shade(colour, -0.3))
			t.Name = "Odds"
		end
	end
	-- (The finest have only two each: under them, the finishes any pet can hatch in.)
	local ch = (w.high - top - 6) / 3
	local f = Look.box(w.body, "Finishes", UDim2.fromOffset(cw * 4 + gap * 3 - 12, ch - 8), UDim2.fromOffset((cw + gap) * 3 + 6, top + ch * 2 + 2), Look.WHITE)
	Look.round(f, 12)
	Look.shade(f, Look.DEEP, Look.INK)
	local luck = Party.running("luck", Workspace:GetServerTimeNow())
	for n, name in { "Gold", "Starlit" } do
		local x = Config.Finishes[name]
		local half = Look.box(f, name, UDim2.fromScale(0.5, 1), UDim2.fromScale((n - 1) * 0.5, 0))
		local size = ch - 10
		pet(Look.box(half, "Art", UDim2.fromOffset(size, size), UDim2.fromOffset(if w.small then 2 else 8, 0)), "fox", false, name)
		local left = size + (if w.small then 6 else 16)
		for k, line in { { x.name, if w.small then 14 else 20, PetTone[name] }, { "Any pet: " .. tostring(x.chance * luck) .. "%", if w.small then 13 else 15, Look.WHITE }, { "Earns x" .. x.worth, if w.small then 13 else 15, Palette.Lime } } :: { { any } } do
			local high = if w.small then 14 else 22
			local t = words(half, "Line" .. k, line[1], line[2], ch / 2 - high * 1.5 - 6 + (k - 1) * high, true, line[3])
			t.TextXAlignment = Enum.TextXAlignment.Left
			t.Position += UDim2.fromOffset(left, -2)
			t.Size = UDim2.new(1, -left, 0, high + 4)
		end
	end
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
		Look.shade(f, Palette.shade(x.colour, 0.6), Look.WHITE)
		local foot = if w.small then 63 else 111
		-- (No taller than it's wide, so that no wing is cut off.)
		local tall = math.min(ch - foot - 2, cw * 1.05)
		pet(Look.box(f, "Art", UDim2.new(1, 0, 0, tall), UDim2.fromOffset(0, 2 + (ch - foot - 2 - tall) / 2)), x.pet.id, not known)
		local function line(name: string, text: string, size: number, y: number, rowsOf: number, show: boolean, colour: Color3?)
			local t = words(f, name, text, size, ch - foot + y, show, colour)
			t.TextWrapped, t.TextTruncate = true, Enum.TextTruncate.None
			t.Position, t.Size = UDim2.fromOffset(4, ch - foot + y), UDim2.new(1, -8, 0, math.ceil(size * 1.12) * rowsOf)
		end
		if w.small then
			line("Name", if known then x.pet.name else x.from, 13, 0, 2, true)
			line("When", if x.on then "On now!" else x.when, 13, 29, 2, false, if x.on then Palette.shade(Palette.Red, -0.1) else Look.FADED)
		else
			line("Name", if known then x.pet.name else "???", 15, 0, 2, true)
			line("From", x.from, 13, 37, 2, true, Palette.shade(x.colour, -0.35))
			line("When", if x.on then "On now!" else x.when, 13, 73, 2, false, if x.on then Palette.shade(Palette.Red, -0.1) else Look.FADED)
		end
	end
end

---------------------------------------------------------------------------------------------------
-- Weapons
---------------------------------------------------------------------------------------------------
type Press = { text: string, colour: Color3, press: () -> (), name: string }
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
-- On sale; or not yet, but the owner's looking (they can try it for nothing: Services/Shop).
local function offered(item: Products.Item?): boolean
	return item ~= nil and (item.product > 0 or Menus.owner)
end
-- (To the last one: a price is never rounded.)
local function exact(n: number): string
	local s = tostring(math.floor(n))
	return if #s > 3 then string.sub(s, 1, -4) .. "," .. string.sub(s, -3) else s
end
local function cost(item: Products.Item): string
	if item.product <= 0 then
		return "Try it free"
	end
	local price = Menus.robux(item.product)
	return if price then exact(price) .. " Robux" else "Robux"
end
local function get(item: Products.Item, text: string?): Press
	return {
		name = "Get" .. item.id,
		text = text or cost(item),
		colour = Palette.Lime,
		press = function()
			Menus.ask("buy", item.id)
		end,
	}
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

local function weapons(w: Panel.Window)
	local order: { string } = {}
	local bought = premium("weapon", Config.Weapons, save.weapons)
	if #bought > 0 then
		tabs(w, { { "Mine", "Weapons" }, { "Premium", "Premium" } })
	end
	local five = 0
	for name, x in Config.Weapons do
		if not x.premium then
			five += 1
			if tab ~= "Premium" then
				order[x.order] = name
			end
		end
	end
	if tab == "Premium" then
		order = bought
	end
	local gap = 10
	local cw = (w.wide - gap * (five - 1)) / five
	local x0 = 0
	if tab == "Premium" then
		-- (Only a few of them: wider, and in the middle.)
		cw *= 1.35
		x0 = (w.wide - #order * (cw + gap) + gap) / 2
	end
	for k, name in order do
		local x = Config.Weapons[name]
		local own, using = save.weapons[name] == true, save.weapon == name
		local item = if x.premium then Products.selling("weapon", name) else nil
		local f = card(w.body, name, x0 + (k - 1) * (cw + gap), 0, cw, w.high, if using then Palette.Lime else nil, if using then 4 else nil)
		local bh = if w.small then 44 else 50
		local art = w.high - bh - (if w.small then 138 else 196)
		local box = Look.box(f, "Art", UDim2.fromOffset(cw, art), UDim2.fromOffset(0, 4))
		Hud.weaponIcon(box, name)
		words(f, "Name", x.name, math.min(if w.small then 15 else 20, math.floor((cw - 12) / (#x.name * 0.6))), art + 4, true)
		local line = words(f, "Line", x.line, if w.small then 13 else 16, art + (if w.small then 22 else 32), false, Look.FADED)
		line.TextWrapped = true
		line.TextTruncate = Enum.TextTruncate.None
		line.Size = UDim2.new(1, -12, 0, if w.small then 30 else 42)
		line.Position += UDim2.fromOffset(6, 0)
		local y = art + (if w.small then 52 else 76)
		for n, s in { { "Damage", x.damage / 20 }, { "Steal", x.grip / 39 }, { "Speed", 0.42 / x.cooldown }, { "Reach", x.reach / 16 } } :: { { any } } do
			local high = if w.small then 17 else 26
			local t = words(f, s[1], s[1], if w.small then 13 else 16, y + (n - 1) * high, true)
			t.TextXAlignment = Enum.TextXAlignment.Left
			t.Position = UDim2.fromOffset(8, y + (n - 1) * high)
			local bar = Look.box(f, s[1] .. "Bar", UDim2.new(1, if w.small then -70 else -78, 0, if w.small then 7 else 10), UDim2.fromOffset(if w.small then 62 else 69, y + (n - 1) * high + (if w.small then 5 else 6)), Color3.fromRGB(206, 210, 224))
			Look.round(bar, -1)
			local fill = Look.box(bar, "Fill", UDim2.fromScale(math.clamp(s[2], 0.08, 1), 1), nil, ({ Palette.Red, Palette.Orange, Palette.Yellow, Palette.Sky })[n])
			Look.round(fill, -1)
		end
		local b = Look.button(f, "Get", UDim2.new(1, -16, 0, bh), if using then Palette.StoneDark elseif own then Palette.Blue elseif item or save.money >= x.price then Palette.Lime else Palette.StoneDark, if using then "In hand" elseif own then "Use" elseif item then cost(item) else Short.money(x.price), if w.small then 16 else 22, function()
			if item and not own then
				Menus.ask("buy", item.id)
			elseif not using then
				Menus.ask("weapon", name)
			end
		end)
		b.Position = UDim2.new(0, 8, 1, -bh - 8)
	end
end

---------------------------------------------------------------------------------------------------
-- Abilities, trails and auras
---------------------------------------------------------------------------------------------------
local function wrap(t: TextLabel)
	t.TextWrapped = true
	t.TextTruncate = Enum.TextTruncate.None
end

-- One thing to have: its picture, its name, how often, what it does, and a button or two.
type Thing = { name: string, title: string, note: string, line: string, picture: (Instance) -> (), back: Color3, lit: boolean, presses: { Press } }
local function thing(w: Panel.Window, o: Thing, x: number, y: number, cw: number, ch: number)
	local f = card(w.body, o.name, x, y, cw, ch, if o.lit then Palette.Lime else nil, if o.lit then 4 else nil)
	local art = if w.small then 28 else 78
	local box = Look.box(f, "Art", UDim2.fromOffset(art, art), UDim2.fromOffset(if w.small then 4 else 8, if w.small then 4 else 8), o.back)
	Look.round(box, 14)
	o.picture(box)
	local left = art + (if w.small then 10 else 18)
	local n = words(f, "Name", o.title, if w.small then 15 else 20, if w.small then -1 else 12, true)
	n.TextXAlignment = Enum.TextXAlignment.Left
	n.Position = UDim2.fromOffset(left, n.Position.Y.Offset)
	n.Size = UDim2.new(1, -left - 4, 0, if w.small then 20 else 48)
	if not w.small then
		wrap(n)
		n.TextYAlignment = Enum.TextYAlignment.Top
	end
	local wait_ = words(f, "Wait", o.note, if w.small then 13 else 16, if w.small then 15 else 58, true, Palette.shade(Palette.Purple, -0.1))
	wait_.TextXAlignment = Enum.TextXAlignment.Left
	wait_.Position = UDim2.fromOffset(left, wait_.Position.Y.Offset)
	wait_.Size = UDim2.new(1, -left - 4, 0, 18)
	local bh = if w.small then 44 else 46
	local line = words(f, "Line", o.line, if w.small then 13 else 17, 0, false, Look.FADED)
	wrap(line)
	line.Position = UDim2.fromOffset(6, art + (if w.small then 2 else 14))
	line.Size = UDim2.new(1, -12, 1, -art - bh - (if w.small then 8 else 26))
	local each = #o.presses
	for k, d in o.presses do
		local b = Look.button(f, d.name, UDim2.new(1 / each, if each > 1 then -11 else -14, 0, bh), d.colour, d.text, if each > 1 then (if w.small then 13 else 17) else (if w.small then 16 else 21), d.press)
		b.Position = UDim2.new((k - 1) / each, if k == 1 then 7 else 4, 1, -bh - (if w.small then 3 else 7))
	end
end
-- Which of the two buttons an ability is on: press to put it there, or to take it off.
local function slots(name: string): { Press }
	local out: { Press } = {}
	for s = 1, Config.Slots do
		table.insert(out, {
			name = "Slot" .. s,
			text = "Slot " .. s,
			colour = if save.slots[s] == name then Palette.Lime else Palette.Blue,
			press = function()
				Menus.ask("ability", { name = name, slot = s })
			end,
		})
	end
	return out
end

local function abilities(w: Panel.Window)
	local order: { string } = {}
	local bought = premium("ability", Config.Abilities, save.abilities)
	if #bought > 0 then
		tabs(w, { { "Mine", "Abilities" }, { "Premium", "Premium" } })
	end
	if tab == "Premium" then
		order = bought
	else
		for name, x in Config.Abilities do
			if not x.premium then
				order[x.order] = name
			end
		end
	end
	local gap = if w.small then 8 else 10
	local foot = if w.small then 0 else 34 -- (a phone has no room under the cards: it goes in the header)
	local cols = 4
	local cw, ch = (w.wide - gap * 3) / 4, (w.high - foot - gap) / 2
	local x0, y0 = 0, 0
	if tab == "Premium" then
		-- (Only a few: one row of bigger ones, in the middle.)
		cols, cw, ch = 3, (w.wide - gap * 2) / 3, math.min(ch * 1.3, w.high - foot)
		x0, y0 = (w.wide - #order * (cw + gap) + gap) / 2, (w.high - foot - ch) / 2
	end
	for k, name in order do
		local x = Config.Abilities[name]
		local own = save.abilities[name] == true
		local item = if x.premium then Products.selling("ability", name) else nil
		thing(w, {
			name = name,
			title = x.name,
			note = "Every " .. x.cooldown .. " s",
			line = x.line,
			picture = function(box)
				Hud.icon(box, x.icon)
			end,
			back = if own then Palette.Purple else Palette.StoneDark,
			lit = table.find(save.slots, name) ~= nil,
			presses = if own
				then slots(name)
				elseif item then { get(item) }
				else {
					{
						name = "Get",
						text = Short.money(x.price),
						colour = if save.money >= x.price then Palette.Lime else Palette.StoneDark,
						press = function()
							Menus.ask("ability", { name = name })
						end,
					},
				},
		}, x0 + ((k - 1) % cols) * (cw + gap), y0 + ((k - 1) // cols) * (ch + gap), cw, ch)
	end
	local say = if Menus.touch then "Take two into the arena. Each gets a purple button." else "Take two into the arena: press 1 and 2 to use them."
	if not w.small then
		local t = words(w.body, "Keys", say, 18, w.high - foot + 6, true)
		t.Size = UDim2.new(1, 0, 0, foot - 4)
	elseif #bought == 0 then
		local t = words(w.head, "TabNote", say, 14, 0, true, Look.WHITE)
		t.Size = UDim2.new(1, -230, 1, 0)
		t.Position = UDim2.fromOffset(180, 0)
	end
end

-- The ones for sale, dearest last, then the ones that are earned: by winning, and in season (only
-- this season's, and any you have).
local function styleList(kind: string): { string }
	local season = Seasons.running(Workspace:GetServerTimeNow()).season
	local list: { string } = {}
	for name, x in Config.Styles do
		local fits = x.kind == kind or (kind == "wings" and x.kind == "crown")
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

-- One of them, drawn as it looks on somebody.
local function worn(parent: Instance, name: string)
	local trail = Config.Styles[name].kind == "trail"
	Look.model(parent, "Picture", function(world)
		Style.build(name, world)
	end, if trail then Vector3.new(-5, 8.4, -9) else Vector3.new(0, 0.8, -11), if trail then Vector3.new(0.1, 0.5, 0.9) else Vector3.new(0, 0.3, 0), 26)
end

local function styles(w: Panel.Window)
	local gap = if w.small then 8 else 10
	local kind = if tab == "Auras" then "aura" elseif tab == "Wings" then "wings" else "trail"
	local names = { { "Mine", "Trails" }, { "Auras", "Auras" } }
	if Config.Vespera.on or save.styles.MonarchWings or save.styles.VesperaCrown then
		table.insert(names, { "Wings", "Wings" })
	end
	tabs(w, names)
	local list = styleList(kind)
	-- (Shared out evenly between the pages: never one or two left over on the last.)
	local pages = math.max(1, math.ceil(#list / 8))
	local per = math.max(5, math.ceil(#list / pages))
	page = math.clamp(page, 1, pages)
	-- (Room for the arrows only when there's another page.)
	local side = if pages > 1 then (if w.small then 50 else 52) else 0
	local cw = (w.wide - side * 2 - gap * (per - 1)) / per
	local shown = math.clamp(#list - (page - 1) * per, 1, per)
	local x0 = (w.wide - shown * (cw + gap) + gap) / 2
	local running = Seasons.running(Workspace:GetServerTimeNow())
	for n = 1, per do
		local name = list[(page - 1) * per + n]
		local x = if name then Config.Styles[name] else nil
		if name and x then
			local own = save.styles[name] == true
			local on = save[x.kind] or ""
			local f = card(w.body, name, x0 + (n - 1) * (cw + gap), 0, cw, w.high, if on == name then Palette.Lime else Palette.shade(x.to, 0.2), if on == name then 4 else nil)
			Look.shade(f, Palette.shade(x.to, -0.45), Palette.shade(x.to, -0.72))
			local bh = if w.small then 44 else 52
			local high = w.high - bh - (if w.small then 44 else 62)
			local box = Look.box(f, "Art", UDim2.fromOffset(cw, high), UDim2.fromOffset(0, 6))
			worn(box, name)
			local item = if x.premium then seller(name) else nil
			local t = words(f, "Name", x.name, if w.small then 16 else 22, high + (if w.small then 8 else 10), true, Look.WHITE)
			Look.outline(t, 2)
			-- (Not for sale: what it takes instead.)
			local how = if on == name then "Take off" elseif own then "Wear" elseif x.won then string.format("%d/%d wins", math.min(save.won, x.won), x.won) elseif x.stars then "At Star " .. x.stars elseif item then cost(item) elseif x.season then string.format("%d/%d wins", math.min((save.seasons[running.key] or { won = 0 }).won, Config.Season.goals[2]), Config.Season.goals[2]) elseif x.event then "Beat Vespera" else Short.money(x.price)
			local b = Look.button(f, "Get", UDim2.new(1, -12, 0, bh), if on == name then Palette.StoneDark elseif own then Palette.Blue elseif item or (x.price > 0 and save.money >= x.price) then Palette.Lime else Palette.StoneDark, how, math.min(if w.small then 14 else 19, math.floor((cw - 14) / (#how * 0.56))), function()
				if own or x.price > 0 then
					Menus.ask("style", name)
				elseif item then
					Menus.ask("buy", item.id)
				else
					Look.sound("nope")
				end
			end)
			b.Position = UDim2.new(0, 6, 1, -bh - 8)
		end
	end
	if pages > 1 then
		for _, step in { -1, 1 } do
			local b = Look.button(w.body, if step < 0 then "Back" else "Next", UDim2.fromOffset(side - 6, side + 6), if page + step >= 1 and page + step <= pages then Palette.Blue else Palette.StoneDark, if step < 0 then "<" else ">", 22, function()
				page = math.clamp(page + step, 1, pages)
				Menus.draw(true)
			end)
			b.AnchorPoint = Vector2.new(if step < 0 then 0 else 1, 0.5)
			b.Position = UDim2.fromScale(if step < 0 then 0 else 1, 0.5)
		end
	end
end

---------------------------------------------------------------------------------------------------
-- The shop for Robux
---------------------------------------------------------------------------------------------------
-- Everything they'll get is said before they press; Roblox's own window says the price again and asks.
-- One of them on a big card: its picture on the left, and all there is to say beside it.
local function offer(w: Panel.Window, o: Thing, x: number, y: number, cw: number, ch: number)
	local f = card(w.body, o.name, x, y, cw, ch, if o.lit then Palette.Lime else nil, if o.lit then 4 else nil)
	local bh = if w.small then 44 else 50
	local pad = if w.small then 6 else 10
	local art = math.min(ch - bh - pad * 3, cw * 0.36)
	local box = Look.box(f, "Art", UDim2.fromOffset(art, art), UDim2.fromOffset(pad, pad), o.back)
	Look.round(box, 14)
	Look.shade(box, Look.WHITE, Color3.fromRGB(176, 180, 206))
	o.picture(box)
	local left = art + pad * 2 - (if w.small then 2 else 0)
	local size = math.min(if w.small then 16 else 23, math.floor((cw - left - 8) / (#o.title * 0.57)))
	local n = words(f, "Name", o.title, size, pad - (if w.small then 4 else 2), true)
	local note = words(f, "Wait", o.note, if w.small then 13 else 16, pad + (if w.small then 14 else 27), true, Palette.shade(Palette.Purple, -0.2))
	local line = words(f, "Line", o.line, if w.small then 13 else 17, pad + (if w.small then 30 else 51), false, Look.FADED)
	wrap(line)
	line.TextYAlignment = Enum.TextYAlignment.Top
	for _, t in { n, note, line } do
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.Position = UDim2.fromOffset(left, t.Position.Y.Offset)
		t.Size = UDim2.new(1, -left - 6, 0, t.TextSize + 6)
	end
	line.Size = UDim2.new(1, -left - 6, 1, -line.Position.Y.Offset - bh - pad)
	local each = #o.presses
	local gap = if w.small then 6 else 8
	local bw = (cw - pad * 2 - gap * (each - 1)) / each
	for k, d in o.presses do
		local b = Look.button(f, d.name, UDim2.fromOffset(bw, bh), d.colour, d.text, math.min(if w.small then 17 else 23, math.floor((bw - 12) / (#d.text * 0.57))), d.press)
		b.Position = UDim2.new(0, pad + (k - 1) * (bw + gap), 1, -bh - pad + 2)
	end
end

-- ...or one that stands up, with its picture over the words: for when there are only a couple.
local function stand(w: Panel.Window, o: Thing, x: number, cw: number, ch: number)
	local f = card(w.body, o.name, x, 0, cw, ch)
	local small = w.small
	local bh, pad = if small then 44 else 56, if small then 8 else 12
	local text = if small then 74 else 132
	local high = ch - bh - text - pad * 3
	local back = Look.box(f, "Art", UDim2.fromOffset(cw - pad * 2, high), UDim2.fromOffset(pad, pad), o.back)
	Look.round(back, 14)
	Look.shade(back, Look.WHITE, Color3.fromRGB(150, 152, 186))
	local box = Look.box(back, "Box", UDim2.fromOffset(high - 6, high - 6), UDim2.fromScale(0.5, 0.5))
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	o.picture(box)
	local y = high + pad + (if small then 1 else 8)
	words(f, "Name", o.title, if small then 18 else 28, y, true)
	words(f, "Wait", o.note, if small then 13 else 18, y + (if small then 21 else 36), true, Palette.shade(Palette.Purple, -0.2))
	local line = words(f, "Line", o.line, if small then 13 else 18, y + (if small then 39 else 62), false, Look.FADED)
	wrap(line)
	line.TextYAlignment = Enum.TextYAlignment.Top
	line.Position += UDim2.fromOffset(pad, 0)
	line.Size = UDim2.new(1, -pad * 2, 0, if small then 36 else 54)
	local each, gap = #o.presses, 8
	local bw = (cw - pad * 2 - gap * (each - 1)) / each
	for k, d in o.presses do
		local b = Look.button(f, d.name, UDim2.fromOffset(bw, bh), d.colour, d.text, math.min(if small then 17 else 24, math.floor((bw - 12) / (#d.text * 0.57))), d.press)
		b.Position = UDim2.new(0, pad + (k - 1) * (bw + gap), 1, -bh - pad + 2)
	end
end

local function powers(w: Panel.Window)
	local top: { Thing }, under: { Thing } = {}, {}
	for _, item in Products.list do
		local name = item.gives or ""
		if item.kind == "weapon" then
			local x = Config.Weapons[name]
			local own = save.weapons[name] == true
			if own or offered(item) then
				local using = save.weapon == name
				table.insert(top, {
					name = item.id,
					title = x.name,
					note = x.damage .. " damage to " .. x.targets .. " at once",
					line = x.line,
					picture = function(box)
						Hud.weaponIcon(box, name)
					end,
					back = Palette.Slate,
					lit = using,
					presses = if own
						then {
							{
								name = "Use",
								text = if using then "In hand" else "Use",
								colour = if using then Palette.StoneDark else Palette.Blue,
								press = function()
									if not using then
										Menus.ask("weapon", name)
									end
								end,
							},
						}
						else { get(item) },
				})
			end
		elseif item.kind == "ability" then
			local x = Config.Abilities[name]
			local own = save.abilities[name] == true
			if own or offered(item) then
				table.insert(under, {
					name = item.id,
					title = x.name,
					note = "Every " .. x.cooldown .. " s",
					line = x.line,
					picture = function(box)
						Hud.icon(box, x.icon)
					end,
					back = Palette.Purple,
					lit = table.find(save.slots, name) ~= nil,
					presses = if own then slots(name) else { get(item) },
				})
			end
		end
	end
	-- (The weapons in one row, the powers in another, each as wide as there's room for.)
	local gap = if w.small then 8 else 12
	local ch = (w.high - gap) / 2
	for r, row in { top, under } do
		local cw = (w.wide - gap * (math.max(2, #row) - 1)) / math.max(2, #row)
		for k, o in row do
			offer(w, o, (k - 1) * (cw + gap), (r - 1) * (ch + gap), cw, ch)
		end
	end
end

-- What's used up: more time in a round, and no more waiting for a cocoon.
local function boosts(w: Panel.Window)
	local list: { Thing } = {}
	local more: { Press } = {}
	for _, item in Products.list do
		if item.kind == "time" and offered(item) and save.extra + (item.count or 1) <= Config.Extra.most then
			table.insert(more, get(item, (item.count or 1) .. (if item.product <= 0 then ": free" else ": " .. cost(item))))
		end
	end
	if #more > 0 then
		table.insert(list, {
			name = "Time",
			title = "Extra Time",
			note = if save.extra > 0 then "You have " .. save.extra else "One a round",
			line = "+" .. Config.Extra.seconds .. " seconds for everyone in the round. Press the button by the clock.",
			picture = function(box)
				Hud.icon(box, "Time")
			end,
			back = Palette.Slate,
			lit = false,
			presses = more,
		})
	end
	local item = Products.byId.Hatch
	if save.rush > 0 or (offered(item) and (Menus.owner or Menus.rush())) then
		local left = Economy.longest(save.hatching, Workspace:GetServerTimeNow())
		local press: Press
		if left < (if save.rush > 0 then Config.Rush.use else Config.Rush.least) then
			press = {
				name = "Nothing",
				text = "No cocoon waiting",
				colour = Palette.StoneDark,
				press = function()
					Look.sound("nope")
				end,
			}
		elseif save.rush > 0 then
			press = {
				name = "UseHatch",
				text = "Use it",
				colour = Palette.Blue,
				press = function()
					Menus.ask("rush")
				end,
			}
		else
			press = get(item)
		end
		table.insert(list, {
			name = "Hatch",
			title = "Hatch Now",
			note = if save.rush > 0 then "You have " .. save.rush elseif left > 0 then "Longest wait: " .. Short.time(left) else "For your nests at home",
			line = "Every cocoon in your nests is ready to open right away.",
			picture = function(box)
				Hud.icon(box, "Hatch")
			end,
			back = Palette.Slate,
			lit = false,
			-- (What's in a cocoon is up to chance, so what each can hold is a press away before anyone pays.)
			presses = { press, {
				name = "Odds",
				text = "See the odds",
				colour = Palette.Slate,
				press = function()
					Menus.open("Pets")
					Menus.tab("Book")
				end,
			} },
		})
	end
	local gap = if w.small then 8 else 12
	local cw = (w.wide - gap) / 2
	for k, o in list do
		stand(w, o, (w.wide - #list * (cw + gap) + gap) / 2 + (k - 1) * (cw + gap), cw, w.high)
	end
end

local function looks(w: Panel.Window)
	local now = Workspace:GetServerTimeNow()
	local running = Seasons.running(now)
	local list: { { name: string, item: Products.Item, say: string, wide: number } } = {}
	for _, item in Products.list do
		if item.kind == "season" or item.kind == "style" then
			local name = if item.kind == "season" then running.season.extra else item.gives or ""
			local x = Config.Styles[name]
			if x and (save.styles[name] or offered(item)) then
				local kind = if x.kind == "trail" then "Trail" else "Aura"
				-- (The real last day it's sold: the season's own.)
				table.insert(list, {
					name = name,
					item = item,
					say = if item.kind ~= "season" then kind elseif running.to > now then kind .. ". Only sold until " .. Seasons.short(running.to - 86400) else kind .. ". Only sold this season",
					wide = if item.kind == "season" then 1.5 else 1,
				})
			end
		end
	end
	local gap = if w.small then 8 else 12
	local each = (w.wide - gap * 2) / 3.5
	local x = 0
	for _, o in list do
		local s = Config.Styles[o.name]
		local own, on = save.styles[o.name] == true, save[s.kind] == o.name
		local cw, high = each * o.wide, w.high
		local f = card(w.body, o.name, x, 0, cw, high, if on then Palette.Lime elseif o.wide > 1 then Palette.Gold else Palette.shade(s.to, 0.2), if on or o.wide > 1 then 4 else nil)
		x += cw + gap
		Look.shade(f, Palette.shade(s.to, -0.45), Palette.shade(s.to, -0.72))
		local bh = if w.small then 44 else 52
		local under = bh + (if w.small then 54 else 74)
		worn(Look.box(f, "Art", UDim2.fromOffset(cw, high - under), UDim2.fromOffset(0, 6)), o.name)
		if o.wide > 1 then
			local tag = Look.box(f, "Tag", UDim2.fromOffset(if w.small then 84 else 112, if w.small then 20 else 28), UDim2.fromOffset(10, 10), Palette.Gold)
			Look.round(tag, -1)
			local t = Look.text(tag, "Word", if w.small then 13 else 16, true, Look.INK)
			t.Text, t.Size = "In season", UDim2.fromScale(1, 1)
		end
		Look.outline(words(f, "Name", s.name, if w.small then 17 else 24, high - under + (if w.small then 4 else 6), true, Look.WHITE), 2)
		words(f, "Say", o.say, if w.small then 13 else 17, high - under + (if w.small then 25 else 36), true, Palette.shade(s.colour, 0.35))
		local b = Look.button(f, "Get", UDim2.new(1, -12, 0, bh), if on then Palette.StoneDark elseif own then Palette.Blue else Palette.Lime, if on then "Take off" elseif own then "Wear" else cost(o.item), if w.small then 15 else 21, function()
			if own then
				Menus.ask("style", o.name)
			else
				Menus.ask("buy", o.item.id)
			end
		end)
		b.Position = UDim2.new(0, 6, 1, -bh - 8)
	end
end

-- Whether there's a shop to show this player: something on sale, or bought already.
function Menus.selling(): boolean
	return Menus.owner or Products.any() or (save ~= nil and (save.extra > 0 or save.rush > 0 or #premium("weapon", Config.Weapons, save.weapons) + #premium("ability", Config.Abilities, save.abilities) > 0))
end
local function shop(w: Panel.Window)
	tabs(w, { { "Mine", "Powers" }, { "Boosts", "Boosts" }, { "Looks", "Looks" } })
	if tab == "Looks" then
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
		{ "Paw", "Open it at home", "Every cocoon has a pet inside. Four can open at once.", Palette.Purple },
		{ "Coin", "Grow", "Pets earn money for training, weapons and abilities.", Palette.Gold },
	} :: { { any } } do
		local f = card(w.body, "Step" .. k, (k - 1) * (cw + gap), 0, cw, w.high - foot, s[4], 3)
		Look.shade(f, Palette.shade(s[4], 0.6), Look.WHITE)
		local art = (w.high - foot) * 0.5
		local box = Look.box(f, "IconBox", UDim2.fromOffset(art, art), UDim2.new(0.5, 0, 0, 6))
		box.AnchorPoint = Vector2.new(0.5, 0)
		Hud.icon(box, s[1])
		words(f, "Title", k .. ". " .. s[2], if w.small then 17 else 23, art + 8, true)
		local t = words(f, "Text", s[3], if w.small then 13 else 18, 0, false, Look.FADED)
		t.TextWrapped = true
		t.TextTruncate = Enum.TextTruncate.None
		t.TextYAlignment = Enum.TextYAlignment.Top
		t.Position = UDim2.fromOffset(10, art + (if w.small then 32 else 42))
		t.Size = UDim2.new(1, -20, 1, -art - (if w.small then 36 else 48))
	end
	local t = words(w.body, "Keys", if Menus.touch then "The hand grabs, the weapon swings, the bolt is speed, purple is abilities. Hold the hand to let go." else "Grab: E     Swing: click     Boost: Q     Abilities: 1, 2     Let go: hold E", if w.small then 14 elseif Menus.touch then 18 else 19, w.high - foot + 8, true, Look.INK)
	t.Size = UDim2.new(1, 0, 0, foot - 6)
end

---------------------------------------------------------------------------------------------------
-- The day's goals, and stars
---------------------------------------------------------------------------------------------------
local function bar(parent: Instance, name: string, wide: number, high: number, share: number, colour: Color3): Frame
	local back = Look.box(parent, name, UDim2.fromOffset(wide, high), nil, Look.INK, 0.86)
	Look.round(back, -1)
	local fill = Look.box(back, "Fill", UDim2.fromScale(math.clamp(share, 0, 1), 1), nil, colour)
	Look.round(fill, -1)
	fill.Visible = share > 0.02
	return back
end

local function hours(seconds: number): string
	local minutes = math.max(1, math.floor(seconds / 60))
	return if minutes >= 60 then minutes // 60 .. " h " .. minutes % 60 .. " min" else minutes .. " min"
end
local function today(w: Panel.Window)
	local now = Workspace:GetServerTimeNow()
	local list = Goals.list(save.goals, Menus.me, now)
	local gap = if w.small then 7 else 10
	local foot = if w.small then 58 else 84
	local high = (w.high - foot - gap * #list) / #list
	local done = 0
	for k, g in list do
		done += if g.paid then 1 else 0
		local f = card(w.body, "Goal" .. k, 0, (k - 1) * (high + gap), w.wide, high, if g.paid then Palette.Lime else nil, if g.paid then 3.5 else nil)
		if g.paid then
			Look.shade(f, Palette.shade(Palette.Lime, 0.72), Look.WHITE)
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
		local n = words(f, "Count", g.did .. "/" .. g.most, if w.small then 14 else 18, high / 2 + (if w.small then 2 else 4), true, Look.FADED)
		n.TextXAlignment = Enum.TextXAlignment.Left
		n.Position += UDim2.fromOffset(left + long + 10, 0)
		n.Size = UDim2.fromOffset(if w.small then 56 else 80, n.TextSize + 6)
		local pay = words(f, "Pay", if g.paid then "Done!" else "+" .. Short.money(Goals.pay(Menus.income)), if w.small then 18 else 25, 0, true, Color3.fromRGB(40, 140, 60))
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

local KINDS: { { string } } = { { "speed", "Speed" }, { "strength", "Strength" }, { "power", "Hitting power" }, { "grip", "Grip" } }
local function stars(w: Panel.Window)
	local have = save.stars or 0
	local price = Economy.starPrice(have)
	local all, most = Economy.trained(save.levels)
	local side = if w.small then 210 else 270
	local gap = 12
	-- What you are.
	local a = card(w.body, "Now", 0, 0, side, w.high, Palette.Gold, 3)
	Look.shade(a, Look.DEEP, Look.INK)
	local art = math.min(side - 60, w.high - (if w.small then 86 else 130))
	local box = Look.box(a, "IconBox", UDim2.fromOffset(art, art), UDim2.new(0.5, 0, 0, if w.small then 4 else 14))
	box.AnchorPoint = Vector2.new(0.5, 0)
	Hud.icon(box, "Star").ImageTransparency = if have > 0 then 0 else 0.55
	local y = art + (if w.small then 6 else 20)
	words(a, "Star", if have > 0 then "Star " .. have .. " of " .. Config.Stars.most else "No stars yet", if w.small then 24 else 34, y, true, Palette.Yellow)
	words(a, "Lift", if have > 0 then string.format("Pets earn +%d%%", math.floor((Economy.starLift(have) - 1) * 100 + 0.5)) else "Your first one is waiting", if w.small then 14 else 18, y + (if w.small then 30 else 42), true, Look.WHITE)
	-- What's next.
	local x0, across = side + gap, w.wide - side - gap
	if not price then
		local t = words(w.body, "Title", "Every star there is. Nobody goes higher!", if w.small then 19 else 27, w.high / 2 - 20, true)
		t.Position = UDim2.fromOffset(x0, w.high / 2 - 20)
		t.Size = UDim2.fromOffset(across, 40)
		return
	end
	local title = words(w.body, "Title", "Evolve to Star " .. have + 1, if w.small then 21 else 30, 0, true)
	title.Position, title.Size, title.TextXAlignment = UDim2.fromOffset(x0, 0), UDim2.fromOffset(across, title.TextSize + 6), Enum.TextXAlignment.Left
	local rows: { { any } } = {
		{ "Everything your pets earn goes up, for good: +" .. math.floor(Config.Stars.lift * 100 + 0.5) .. "%.", Color3.fromRGB(40, 130, 60) },
		{ Short.one(Config.Stars.gift, true) .. " cocoon, straight away.", Color3.fromRGB(40, 130, 60) },
		{ "Your training starts again from 0.", Palette.shade(Palette.Red, -0.25) },
		{ "You keep every pet, weapon, ability and style.", Look.FADED },
	}
	for _, s in Config.Styles do
		if s.stars == have + 1 then
			rows[2][1] = Short.one(Config.Stars.gift, true) .. " cocoon, and the " .. s.name .. " " .. s.kind .. "."
		end
	end
	local size = if w.small then 14 else 18
	for k, r in rows do
		local t = words(w.body, "Row" .. k, r[1], size, title.TextSize + 8 + (k - 1) * (size + 6), true, r[2])
		t.Position, t.Size, t.TextXAlignment = UDim2.fromOffset(x0, t.Position.Y.Offset), UDim2.fromOffset(across, size + 6), Enum.TextXAlignment.Left
	end
	-- How far along the training is.
	local bh = if w.small then 44 else 60
	local top = title.TextSize + 8 + 4 * (size + 6) + (if w.small then 4 else 14)
	local each = (w.high - bh - 10 - top) / 4
	for k, kind in KINDS do
		local level = save.levels[kind[1]]
		local t = words(w.body, "Kind" .. k, kind[2], if w.small then 13 else 17, 0, true)
		t.Position, t.Size, t.TextXAlignment = UDim2.fromOffset(x0, top + (k - 1) * each), UDim2.fromOffset(if w.small then 100 else 130, each), Enum.TextXAlignment.Left
		local b = bar(w.body, "Bar" .. k, across - (if w.small then 160 else 200), if w.small then 11 else 15, level / Config.TopLevel, if level >= Config.TopLevel then Palette.Lime else Palette.Sky)
		b.AnchorPoint = Vector2.new(0, 0.5)
		b.Position = UDim2.fromOffset(x0 + (if w.small then 104 else 134), top + (k - 0.5) * each)
		local n = words(w.body, "Count" .. k, level .. "/" .. Config.TopLevel, if w.small then 13 else 17, 0, true, Look.FADED)
		n.Position, n.Size, n.TextXAlignment = UDim2.fromOffset(x0 + across - 54, top + (k - 1) * each), UDim2.fromOffset(54, each), Enum.TextXAlignment.Right
	end
	local ready = all >= most
	local sure = false
	local b, does = nil :: any, nil :: any
	b, does = Look.button(w.body, "Evolve", UDim2.fromOffset(across, bh), if ready and save.money >= price then Palette.Gold else Palette.StoneDark, if ready then "Evolve  " .. Short.money(price) else string.format("Training: %d of %d levels", all, most), if w.small then 19 else 26, function()
		if not ready then
			Look.sound("nope")
		elseif save.money < price or sure then
			Menus.ask("evolve")
		else
			sure = true
			does.Text = "Sure? Training goes back to 0"
		end
	end)
	b.Position = UDim2.fromOffset(x0, w.high - bh)
end

-- What can be different about a round, and how often.
local function twists(w: Panel.Window)
	local list = {}
	local plain = 100
	for _, x in Config.Twists do
		table.insert(list, x)
		plain -= x.chance
	end
	table.sort(list, function(a, b)
		return a.order < b.order
	end)
	local gap = 10
	local foot = if w.small then 28 else 44
	local cw, ch = (w.wide - gap * 2) / 3, (w.high - foot - gap) / 2
	for k, x in list do
		local f = card(w.body, "Twist" .. k, ((k - 1) % 3) * (cw + gap), ((k - 1) // 3) * (ch + gap), cw, ch)
		local art = if w.small then 46 else 84
		local box = Look.box(f, "IconBox", UDim2.fromOffset(art, art), UDim2.new(0.5, 0, 0, if w.small then 2 else 4))
		box.AnchorPoint = Vector2.new(0.5, 0)
		Hud.icon(box, x.icon)
		words(f, "Title", x.name, if w.small then 16 else 21, art + 2, true)
		local t = words(f, "Text", x.line, if w.small then 13 else 15, 0, false, Look.FADED)
		t.TextWrapped = true
		t.TextTruncate = Enum.TextTruncate.None
		t.TextYAlignment = Enum.TextYAlignment.Top
		t.Position = UDim2.fromOffset(8, art + (if w.small then 22 else 30))
		t.Size = UDim2.new(1, -16, 0, if w.small then 30 else 38)
		local odds = words(f, "Odds", x.chance .. "%", if w.small then 13 else 17, 0, true, Palette.shade(Palette.Purple, -0.1))
		odds.AnchorPoint = Vector2.new(1, 0)
		odds.Position = UDim2.new(1, -10, 0, if w.small then 5 else 8)
		odds.Size = UDim2.fromOffset(50, 20)
		odds.TextXAlignment = Enum.TextXAlignment.Right
	end
	local t = words(w.body, "Plain", plain .. "% of rounds are plain. The same twist never comes twice running.", if w.small then 13 else 17, w.high - foot + (if w.small then 5 else 12), true, Look.INK)
	t.Size = UDim2.new(1, 0, 0, foot - 12)
end

local function settings(w: Panel.Window)
	local s = save.settings
	local high = math.min(if w.small then 74 else 92, (w.high - 30) / 4)
	local function row(k: number, name: string, about: string): Frame
		local f = card(w.body, name, 0, (k - 1) * (high + 10), w.wide, high)
		local t = words(f, "Name", name, if w.small then 19 else 25, high / 2 - (if w.small then 22 else 30), true)
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.Position += UDim2.fromOffset(16, 0)
		local a = words(f, "About", about, if w.small then 13 else 16, high / 2 + 2, false, Look.FADED)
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
			local b = Look.button(f, "Step" .. step, UDim2.fromOffset(size, size), if step == 0 then (if on then Palette.Red else Palette.StoneDark) elseif on then Palette.Lime else Color3.fromRGB(196, 200, 214), if step == 0 then "Off" else "", if w.small then 13 else 15, function()
				s[n[2]] = value
				Menus.onSetting(s)
				Menus.ask("setting", { [n[2]] = value })
				Menus.draw(true)
			end)
			b.Position = UDim2.new(1, -16 - (6 - step) * (size + 6) + 6, 0.5, -size / 2)
		end
	end
	for k, n in { { "Calm effects", "calm", "No screen shake, fewer sparks", "Calm" }, { "Orin's tips", "tips", "What he says when you haven't asked", "Tips" } } do
		local f = row(k + 2, n[1], n[3])
		local b = Look.button(f, n[4], UDim2.fromOffset(size * 3, size), if s[n[2]] then Palette.Lime else Palette.StoneDark, if s[n[2]] then "On" else "Off", if w.small then 17 else 22, function()
			s[n[2]] = not s[n[2]]
			Menus.onSetting(s)
			Menus.ask("setting", { [n[2]] = s[n[2]] })
			Menus.draw(true)
		end)
		b.Position = UDim2.new(1, -16 - size * 3, 0.5, -size / 2)
	end
end

---------------------------------------------------------------------------------------------------
local MENUS: { [string]: { title: string, icon: string, high: number?, spends: boolean?, draw: (w: Panel.Window) -> (), of: () -> string } } = {
	Pets = {
		title = "Pets",
		icon = "Paw",
		spends = true,
		draw = function(w)
			tabs(w, { { "Mine", "My pets" }, { "Book", "Pet book" }, { "Special", "Event pets" } })
			if tab == "Book" then
				book(w)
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
			tabs(w, { { "Mine", "Now" }, { "Year", "All year" }, { "Codes", "Codes" } })
			Calendar.draw(w, tab, save, Workspace:GetServerTimeNow())
		end,
		of = function()
			local running, chance = Seasons.running(Workspace:GetServerTimeNow())
			local r = save.seasons[running.key]
			if tab == "Codes" then
				return "codes" .. Calendar.answers() -- (nothing else redraws it: somebody may be typing)
			end
			return tab .. running.key .. chance .. (if r then r.won .. "/" .. r.got else "")
		end,
	},
	Weapons = {
		title = "Weapons",
		icon = "Bat",
		spends = true,
		draw = weapons,
		of = function()
			local bits = { save.weapon, tab }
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
		high = 580,
		draw = shop,
		of = function()
			local bits = { tab, save.weapon, save.slots[1], save.slots[2], save.trail, save.aura, save.extra, Seasons.running(Workspace:GetServerTimeNow()).key, tostring(Menus.owner) } :: { any }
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
			return tab .. table.concat(bits, " ") .. save.slots[1] .. save.trail .. save.weapon
		end,
	},
	Abilities = {
		title = "Abilities",
		icon = "Boost",
		spends = true,
		high = 560,
		draw = abilities,
		of = function()
			local bits = { save.slots[1], save.slots[2], tab }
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
		high = 420,
		draw = styles,
		of = function()
			local bits = { tab, page, save.trail, save.aura, save.wings, save.crown, save.won } :: { any }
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
			tabs(w, { { "Mine", "Today" }, { "Stars", "Stars" } })
			if tab == "Stars" then
				stars(w)
			else
				today(w)
			end
		end,
		of = function()
			local bits = { tab, tostring(save.stars), tostring(math.floor(Goals.left(Workspace:GetServerTimeNow()) / 60)) }
			for _, g in Goals.list(save.goals, Menus.me, Workspace:GetServerTimeNow()) do
				table.insert(bits, g.kind .. g.did .. tostring(g.paid))
			end
			for _, kind in KINDS do
				table.insert(bits, tostring(save.levels[kind[1]]))
			end
			table.insert(bits, tostring(save.money >= (Economy.starPrice(save.stars or 0) or 0)))
			return table.concat(bits, " ")
		end,
	},
	Owner = { title = "Owner", icon = "Crown", draw = OwnerPanel.draw, of = OwnerPanel.of },
	Guide = { title = "How to play", icon = "Star", high = 470, draw = function(w)
		tabs(w, { { "Mine", "The game" }, { "Twists", "Round twists" } })
		if tab == "Twists" then
			twists(w)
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

function Menus.open(name: string)
	local menu = MENUS[name]
	if not menu or not save then
		return
	end
	if Panel.current() == name then
		Panel.close()
		return
	end
	tab, page = "Mine", 1
	window = Panel.show(name, menu.title, menu.icon, menu.high)
	Menus.draw(true)
end

-- The same menu again, on the same page, after the screen has been put up afresh.
function Menus.again(name: string)
	local menu = MENUS[name]
	if menu and save then
		window = Panel.show(name, menu.title, menu.icon, menu.high)
		Menus.draw(true)
	end
end

-- Shows this pet as the one that's picked.
function Menus.pick(uid: number)
	chosen = uid
	Menus.draw(true)
end

function Menus.tab(name: string)
	tab = name
	Menus.draw(true)
end

function Menus.set(new: any)
	save = new
	Menus.draw()
	local bag = window and Panel.current() == window.name and window.head:FindFirstChild("TabPurse")
	if bag then
		(bag :: any).Amount.Text = Short.money(new.money)
	end
end

return Menus
