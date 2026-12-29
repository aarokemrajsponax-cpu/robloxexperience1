-- The While You Wait phone, on every size of screen: its first page, both games played by somebody who can see
-- what's coming, all of Petstagram, a pet being cuddled, and putting itself away when there's a round to play.
-- lune run tests/phone.luau [folder] also writes each screen for drawing.
local Load = require("./load")
local process = require("@lune/process")
local Draw = require("./draw")
local check = Load.check
local dir = process.args[1]
local roblox = Load.roblox
local Vector2, Enum = roblox.Vector2, roblox.Enum
if dir then
	for n, sheet in Load.module("src/shared/Art").sheets do
		sheet.id = ({ Icons = 1, Gear = 2, Season = 4, Style = 5, Pets1 = 7, Pets2 = 8, More = 9 })[n]
	end
end
local typing = nil
Load.services.UserInputService = Load.services.UserInputService or {
	GetFocusedTextBox = function()
		return typing
	end,
}
local me = { UserId = 7, DisplayName = "Tyler", GetAttribute = function() end }
local other = { UserId = 8, DisplayName = "Mika", GetAttribute = function(_, name)
	return ({ Best_flaps = 31, Best_dunks = 12 })[name]
end }
Load.players = { me, other }
Load.services.Players.LocalPlayer = me

local Look = Load.module("src/client/UI/Look")
local Clips = Load.module("src/client/Phone/Clips")
local Gram = Load.module("src/client/Phone/Gram")
local Handset = Load.module("src/client/Phone/Handset")
local Pets = Load.module("src/shared/Pets")
local Config = Load.module("src/shared/Config")

local asked = {}
Handset.ask = function(what, about)
	table.insert(asked, { what, about })
end
local pets = {}
for n, id in { "pup", "fox", "pup", "lion", "owl", "duck", "whale", "kraken", "dragon", "monarch" } do
	table.insert(pets, { uid = n, id = id, level = n, finish = if n == 3 then "Gold" elseif n == 5 then "Starlit" else nil })
end
local save = { pets = pets, buddy = 2, phone = { flaps = 0, dunks = 4, cuddles = 3 } }
Handset.save = function()
	return save
end

local only = require("@lune/process").env.DEVICE or ""
for _, device in Draw.devices do
	local name, w, h, touch = device[1], device[2], device[3], device[4]
	local k, room = Look.fit(Vector2.new(w, h), touch)
	Look.scale = k
	local small = math.min(room.X, room.Y) < 500
	local gui = Load.Instance.new("PlayerGui")
	Handset.mount(gui, room, touch)
	local g = Draw.on(gui, "Phone")
	local now = 100
	local view = { free = true, button = true, left = 41 }
	local function run(seconds, each)
		for _ = 1, math.floor(seconds * 60 + 0.5) do
			now += 1 / 60
			if view.left then
				view.left = math.max(0, view.left - 1 / 60)
			end
			if each then
				each()
			end
			Handset.step(now, 1 / 60, view)
		end
	end
	local thin, tiny, cut, out = nil, nil, nil, nil
	local function shot(what, allow)
		cut = cut or Draw.words(gui, Look, allow)
		for _, d in gui:GetDescendants() do
			if d:IsA("TextButton") and touch and d.Visible and d.Size.Y.Scale == 0 and (d.Size.Y.Offset < 44 or (d.Size.X.Scale == 0 and d.Size.X.Offset < 44)) then
				thin = thin or what .. ": " .. d:GetFullName() .. " " .. tostring(d.Size)
			elseif d:IsA("TextLabel") and d.TextSize < 12 and d.TextSize > 3 and #d.Text > 0 then
				tiny = tiny or what .. ": " .. d:GetFullName() .. " " .. d.TextSize
			end
		end
		if dir then
			Draw.screen(gui, { w, h }, dir .. "/" .. name .. "-" .. what .. ".json")
		end
	end
	local peek = Handset.peek
	run(0.2)
	check(name .. ": between rounds there's a phone to press", g.OpenPhone.Visible and not g.Phone.Visible)
	local sign = g.Nudge
	check(name .. ": ...and an arrow that says what it's for, right beside it", sign.Visible and sign.Say.Text == "Play while you wait!" and sign.Position.X.Offset < g.OpenPhone.Position.X.Offset - g.OpenPhone.Size.X.Offset and sign.Position.Y == g.OpenPhone.Position.Y and room.X + sign.Position.X.Offset - sign.Size.X.Offset > room.X / 2)
	run(8)
	check(name .. ": ...for as long as they haven't tried it", sign.Visible)
	shot("closed")
	Load.signalOf(sign, "Activated"):Fire()
	run(0.5)
	check(name .. ": ...pressing the arrow's as good as pressing the phone", Handset.on() and not sign.Visible)
	local body = g.Phone
	-- (Where it is, all of it on the screen, and nothing of it under the top bar.)
	local across, high = body.Size.X.Offset, body.Size.Y.Offset
	check(name .. ": it opens, whole, on the screen", body.Visible and not g.OpenPhone.Visible and high <= room.Y - 58 and across <= room.X and math.abs(body.Position.Y.Offset) < 1, high .. " " .. tostring(body.Position))
	check(name .. ": the first page counts down to the round", peek().parts.clock.Text == "0:33" or peek().parts.clock.Text == "0:32", peek().parts.clock.Text)
	check(name .. ": one of each sort of pet, the finest first; whoever walks with them is on it", #peek().mine() == 10 and peek().mine()[1].id == "kraken" and peek().mine()[10].id == "pup" and peek().favourite().id == "fox", peek().mine()[1].id .. " " .. #peek().mine())
	shot("front")
	view.left, view.aside = nil, true
	run(0.1)
	shot("front-home")
	view.left, view.aside = 60, nil

	-- The two games.
	for _, one in { { "Pet Flaps", "flaps", 9 }, { "Pet Dunks", "dunks", 1 } } do
		peek().open(one[1])
		run(0.4)
		local app = peek().current.app
		check(name .. ": " .. one[1] .. " waits for a tap", app.peek().state == "ready" and peek().parts.back.Visible)
		check(name .. ": Space plays it, on a computer", (Load.bound.PhonePlay ~= nil) == not touch)
		shot(one[2] .. "-ready")
		table.clear(asked)
		if touch then
			app.peek().tap()
		else
			Load.bound.PhonePlay.act("PhonePlay", Enum.UserInputState.Begin, nil)
		end
		local top = 0
		for try = 1, 8 do
			local before = os.clock()
			local frames = 0
			run(18, function()
				local p = app.peek()
				frames += 1
				if p.state == "go" and p.play.bot() then
					p.tap()
				end
				top = math.max(top, p.score)
			end)
			if try == 1 and name == "phone" then
				check(one[1] .. ": cheap enough to play on a phone", (os.clock() - before) / frames < 0.004, string.format("%.2f ms", (os.clock() - before) / frames * 1000))
			end
			if top >= one[3] then
				break
			end
			if app.peek().state == "over" then
				run(0.8)
				app.peek().tap()
			end
		end
		check(name .. ": " .. one[1] .. " can be played (" .. top .. ")", top >= one[3])
		if app.peek().state ~= "go" then
			run(0.8)
			app.peek().tap()
			run(0.3)
		end
		check(name .. ": the server's told it's begun", asked[1] and asked[1][1] == "phone" and asked[1][2].begin == one[2])
		shot(one[2] .. "-play")
		-- A round to play: away it goes, and it's still there after.
		local score = app.peek().score
		view.free = false
		run(0.6)
		check(name .. ": a round begins: it's put away, and the keys are theirs again", not Handset.on() and not body.Visible and not g.OpenPhone.Visible and Load.bound.PhonePlay == nil)
		view.free = true
		run(0.1)
		Handset.open()
		run(0.5)
		check(name .. ": ...and the game waits where they left it", peek().current ~= nil and app.peek().state == "held" and app.peek().score == score, app.peek().state)
		shot(one[2] .. "-held")
		app.peek().tap()
		-- (Left alone, it's soon over.)
		run(12)
		check(name .. ": it ends, and there's another go", app.peek().state == "over")
		shot(one[2] .. "-over")
		peek().front()
		run(0.1)
	end
	shot("front-bests")

	-- Petstagram: all of it, top to bottom.
	Gram.news({ name = "Mika", id = "dragon", finish = "Gold" })
	peek().open("Petstagram")
	run(0.5)
	shot("gram")
	-- (A photo's a photo: nothing in it moves till it's tapped. Then what happened next; and then it's a photo again.)
	local first = peek().current.app.peek().items[1]
	local function where()
		local all = {}
		for _, d in first.stage:GetDescendants() do
			if d:IsA("BasePart") then
				local p = d.CFrame.Position
				table.insert(all, string.format("%.3f %.3f %.3f", p.X, p.Y, p.Z))
			end
		end
		return table.concat(all, ",")
	end
	run(1.5)
	local before = where()
	run(0.5)
	check(name .. ": a photo sits still", first.grown and first.play.Visible and where() == before, first.grown)
	Load.signalOf(first.stage.Press, "Activated"):Fire()
	run(0.7)
	check(name .. ": ...till it's tapped, and then it plays", first.rolling and not first.play.Visible and where() ~= before)
	run(first.playing.long)
	check(name .. ": ...once, and it's a photo again", not first.rolling and first.play.Visible and where() == before)
	local feed = peek().current.page.Feed
	local y, n = 0, 1
	while y < feed.CanvasSize.Y.Offset - feed.Size.Y.Offset and n < 60 do
		y += math.floor(peek().size.Y * 0.7)
		n += 1
		feed.CanvasPosition = Vector2.new(0, y)
		run(0.25)
		if n % 5 == 0 or n == 2 then
			shot("gram-" .. n)
		end
	end
	check(name .. ": there's plenty to look at", n > 12, n)
	peek().front()

	-- Cuddling.
	peek().open("Cuddle")
	run(0.4)
	local c = peek().current.app
	local zones = {}
	c.peek().down()
	-- (Everywhere on the picture; each place it has, and the middle of it.)
	for a = 0, 40 do
		for b = 0, 24 do
			local x, y_ = (b / 12 - 1) * (if small then 0.4 else 0.8), 0.9 - a / 40 * 1.7
			local t = c.peek().feel(x, y_)
			if t then
				local z = zones[t.zone] or { x = 0, y = 0, n = 0, all = {} }
				zones[t.zone] = z
				z.x, z.y, z.n = z.x + x, z.y + y_, z.n + 1
				table.insert(z.all, { x, y_ })
			end
		end
	end
	local missing = {}
	for _, zone in { "top", "cheek", "chin", "ears", "nose", "belly" } do
		if not zones[zone] then
			table.insert(missing, zone)
		end
	end
	for _, z in zones do
		local best = math.huge
		for _, p in z.all do
			local d = (p[1] - z.x / z.n) ^ 2 + (p[2] - z.y / z.n) ^ 2
			if d < best then
				best, z[1], z[2] = d, p[1], p[2]
			end
		end
	end
	check(name .. ": its head, cheeks, chin, ears, nose, tummy: a hand can find them all", #missing == 0, table.concat(missing, " "))
	c.peek().up()
	run(1)
	local kept = peek().best("cuddles")
	local at = zones[c.peek().favourite] or zones.top
	c.peek().point(at[1], at[2])
	c.peek().down()
	run(6, function()
		c.peek().point(at[1] + math.sin(now * 7) * 0.05, at[2] + math.cos(now * 7) * 0.04)
	end)
	local state = c.peek().state
	check(name .. ": stroked, it's happy, its eyes shut, and it purrs", state.joy > 0.6 and state.shut > 0.8 and c.peek().purr.Volume > 0.2, state.joy .. " " .. c.peek().purr.Volume)
	shot("cuddle")
	-- (Back and forth from there across its face, as somebody would.)
	local bent, middle = 0, zones.cheek
	run(18, function()
		local to = 0.5 + 0.5 * math.sin(now * 5)
		c.peek().point(at[1] + (middle[1] - at[1]) * to + math.sin(now * 7) * 0.05, at[2] + (middle[2] - at[2]) * to + math.cos(now * 7) * 0.04)
		for _, hair in c.peek().hairs do
			bent = math.max(bent, math.abs(hair.side) + math.abs(hair.up))
		end
	end)
	check(name .. ": and in the end it loves them, once", state.full and peek().best("cuddles") == kept + 1, peek().best("cuddles") - kept)
	check(name .. ": its fur gives under the hand", bent > 0.15, bent)
	c.peek().up()
	run(12)
	check(name .. ": left alone it nods off, and the purr dies away", state.asleep or state.joy < 0.05)
	shot("cuddle-asleep")
	Handset.close()
	run(0.5)
	check(name .. ": closed, nothing's left running", peek().current == nil and not body.Visible and #body.Screen:GetChildren() == 0, #body.Screen:GetChildren())

	check(name .. ": no words cut off, or too small to read", cut == nil, cut)
	check(name .. ": none under 12", tiny == nil, tiny)
	check(name .. ": every button's big enough for a thumb", thin == nil, thin)
	-- (A new size while it's out: the same thing, put up again to fit.)
	Handset.open("Petstagram")
	run(0.4)
	Handset.mount(gui, room, touch)
	view.left = 3
	Handset.step(now, 1 / 60, view)
	check(name .. ": the window changes size, and it's still open", Handset.on() and peek().current and peek().current.name == "Petstagram")
	Handset.close()
	run(0.5)
	gui:Destroy()
end

-- Every film, on its own, all the way through and round again. (Once is enough: they're the same on all of them.)
local films = 0
for kind in if only == "" or only == "desktop" then Clips.films else {} do
	local page = Load.Instance.new("Frame")
	page.Size = roblox.UDim2.fromOffset(300, 300)
	local film = Clips.play(kind, page, 1, { id = "fox" }, false)
	local ok, why = pcall(function()
		local tries = 0
		while not film.grow() do
			tries += 1
			assert(tries < 4000, "its fur never stops growing")
		end
		local over = false
		for i = 1, math.ceil(film.long * 1.1 * 30) do
			over = film.step(i / 30, 1 / 30) or over
		end
		assert(over, "it never ends")
		film.still()
		assert(Clips.snaps[kind], "nobody's taken its photo")
	end)
	check("the film " .. kind .. " plays through", ok, why)
	film.stop()
	films += 1
end
if films > 0 then
	check("there are eighteen of them", films == 18, films)
end

-- Every pet there is can be on all of it.
if only == "" or only == "tablet" then
	Look.scale = 1
	local gui = Load.Instance.new("PlayerGui")
	Handset.mount(gui, Vector2.new(844, 390), true)
	local bad = nil
	for _, pet in Pets.list do
		save.pets = { { uid = 1, id = pet.id, level = 1, finish = if pet.id == "owl" then "Gold" else nil } }
		for _, app in { "Pet Flaps", "Pet Dunks", "Cuddle" } do
			local ok, why = pcall(function()
				if not Handset.on() then
					Handset.open()
				end
				Handset.peek().open(app)
				local c = Handset.peek().current.app
				if app == "Cuddle" then
					c.peek().point(0, 0.05)
					c.peek().down()
				else
					c.peek().tap()
				end
				local felt = false
				for i = 1, 12 do
					Handset.step(200 + i / 20, 1 / 20, { free = true, button = false })
					felt = felt or app == "Cuddle" and c.peek().touch ~= nil
				end
				if app == "Cuddle" and not felt then
					error("the hand goes through it")
				end
			end)
			bad = bad or if ok then nil else pet.id .. " in " .. app .. ": " .. tostring(why)
		end
	end
	check("every pet can fly, be dunked, and be cuddled", bad == nil, bad)
	save.pets = {}
	check("somebody with no pets yet is lent one", Handset.peek().favourite().id == "pup")
	local most = 0
	for _, about in Config.Phone.games do
		most += about.each
	end
	check("nothing on it pays", Config.Phone.pay == nil and most > 0)
end
if dir then
	Draw.pictures(dir)
end
Load.done()
