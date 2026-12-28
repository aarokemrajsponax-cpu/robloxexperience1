--!strict
-- Petstagram: what the pets, and the people who think they are pets, have been up to. A page of posts to
-- scroll through, each with a little film (Phone/Clips) that plays while it's the one being looked at. All of
-- it is written here, but for what's just happened to somebody in this server, which goes on top.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Palette = require(ReplicatedStorage.Shared.Palette)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Look = require(script.Parent.Parent.UI.Look)
local Clips = require(script.Parent.Clips)
local Host = require(script.Parent.Host)

local Gram: any = { name = "Petstagram" }

local PINK = Color3.fromRGB(255, 92, 122)

-- `who`: who posted it. `face`: a pet's picture, or an icon's. `film`: Phone/Clips. `star`: whose film it is,
-- if it isn't one of the player's own. {pet}: that one's name.
type Post = { who: string, face: string, film: string, says: string, replies: { { string } }, tip: boolean?, star: Clips.Star?, news: boolean? }
local POSTS: { Post } = {
	{ who = "biscuit.pup", face = "pup", film = "zoomies", says = "3 AM. No reason.", replies = { { "alley.tabby", "some of us live here" } } },
	{ who = "arena.clips", face = "Target", film = "tug", says = "They'd been at it for two whole minutes.", replies = { { "bandit", "you two are the best co-workers I've ever had" } } },
	{ who = "gus_is_a_good_boy", face = "pup", film = "goodboy", says = "Day 3. The pack has not accepted me yet.", replies = { { "biscuit.pup", "I don't know this man" }, { "orin", "Gus, please stand up." } } },
	{ who = "orin", face = "Butterfly", film = "shove", says = "Carrying a cocoon? Your weapon button shoves everybody near you away.", replies = { { "arena.clips", "nobody tells you this" } }, tip = true },
	{ who = "nugget.hamster", face = "hamster", film = "sneeze", says = "it's fine. I walked back.", replies = { { "puddle.duck", "saw you go over my pond" } } },
	{ who = "alley.tabby", face = "tabby", film = "shelf", says = "It was in my way.", replies = { { "may", "that was a RARE" }, { "alley.tabby", "it was in my way" } } },
	{ who = "arena.clips", face = "Target", film = "trout", says = "Hit by a trout at full speed. The trout is fine.", replies = { { "kit", "I can still smell it" } } },
	{ who = "you.again", face = "own", film = "dance", says = "POV: you nearly closed the app and {pet} saw.", replies = { { "{pet}", "I can do this all day" } } },
	{ who = "bunny_number_four", face = "bunny", film = "bunnies", says = "I've been living with them for a week. They think I'm one of them.", replies = { { "clover.bunny", "we do not" } } },
	{ who = "orin", face = "Butterfly", film = "asleep", says = "Your pets keep earning while you're gone, for up to 8 hours. Even asleep.", replies = { { "{pet}", "best job I ever had" } }, tip = true },
	{ who = "bandit", face = "raccoon", film = "bin", says = "Just a normal bin. Keep scrolling.", replies = { { "orin", "Bandit." }, { "bandit", "who's Bandit" } } },
	{ who = "puddle.duck", face = "duck", film = "ducks", says = "Every single morning, Kevin.", replies = { { "kevin.duck", "I was resting my eyes" } } },
	{ who = "kit.not.a.person", face = "Hatch", film = "egg", says = "Free cocoon. Walks and everything. Please take me home.", replies = { { "bandit", "I'll take it" }, { "bandit", "why has it got shoes" } } },
	{ who = "orin", face = "Butterfly", film = "fuse", says = "Three pets the same? Fuse them in the Pets menu and you get a finer one.", replies = { { "alley.tabby", "there are THREE of me?" } }, tip = true },
	{ who = "pebble.penguin", face = "penguin", film = "bowling", says = "They told me I couldn't be the ball.", replies = { { "biscuit.pup", "ten out of ten" } } },
	{ who = "arena.clips", face = "Target", film = "chase", says = "The moment everybody noticed Gus had stopped running.", replies = { { "may", "we don't talk about this" } } },
	{ who = "luna.moth", face = "lunamoth", film = "lamp", says = "it's just so pretty", replies = { { "dusk.moth", "every night. every. night." }, { "luna.moth", "look at it though" } } },
	{ who = "orin", face = "Butterfly", film = "friends", says = "Bring a friend. Your pets earn 20% more while they're here!", replies = { { "biscuit.pup", "I'll be anybody's friend" } }, tip = true },
}
Gram.posts = POSTS

local fresh: { Post } = {} -- what's just happened here, newest first
local NEWEST = 3
local liked: { [Post]: boolean } = {}
local page = 0 -- how far down they'd got

type Item = { post: Post, at: number, high: number, box: Frame, stage: Frame, wide: number, heart: Frame, by: TextLabel, big: Frame, popped: number, last: number, playing: Clips.Playing? }
local host: Host.Host? = nil
local items: { Item } = {}
local list: ScrollingFrame? = nil

local function starOf(post: Post): Clips.Star
	local mine = if host then host.pet() else nil
	return post.star or (if mine then { id = mine.id, finish = mine.finish } else { id = "pup" })
end
local function fill(text: string, post: Post): string
	local star = starOf(post)
	return (string.gsub(text, "{pet}", Pets.title(star.id, star.finish)))
end
local function likedBy(post: Post): string
	return if liked[post] then "Liked by you, Orin and Bandit" else "Liked by Orin and Bandit"
end

local function like(item: Item, on: boolean)
	liked[item.post] = on
	Look.tint(item.heart, if on then PINK else Look.FADED)
	item.by.Text = likedBy(item.post)
	if on then
		item.popped = 0
		item.big.Visible = true
		if host then
			host.sound("pop", { pitch = 1.25 })
		end
	end
end

-- Words that take as many lines as they need. Returns how high they came out.
local function para(parent: Instance, name: string, text: string, size: number, x: number, y: number, room: number, colour: Color3): number
	local t = Look.text(parent, name, size, false, colour)
	t.TextWrapped = true
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextYAlignment = Enum.TextYAlignment.Top
	t.Text = text
	local high = Look.tall(text, t.TextSize, false, room - 4) + 2
	t.Position = UDim2.fromOffset(x, y)
	t.Size = UDim2.fromOffset(room, high)
	return high
end

local function build(h: Host.Host, post: Post, k: number, y: number): Item
	local wide = h.size.X
	local small = h.wide
	local box = Look.box(list :: any, "Post" .. k, UDim2.fromOffset(wide, 10), UDim2.fromOffset(0, y))
	local pad = 10
	-- On its side there's the film, and what's said beside it; standing up, one under the other.
	local film = if small then Vector2.new(math.floor(wide * 0.5), h.size.Y - 58) else Vector2.new(wide, math.floor(wide * 0.86))
	local x, room = if small then film.X + 14 else pad, if small then wide - film.X - 26 else wide - pad * 2
	local at = 0

	-- Who.
	local size = if small then 36 else 40
	local face = Look.box(box, "Face", UDim2.fromOffset(size, size), UDim2.fromOffset(x, at + 4), if post.tip then Look.VIOLET else Palette.Pink)
	Look.round(face, -1)
	Look.edge(face, Look.WHITE, 2)
	local pic: string? = if post.face == "own" then starOf(post).id else (if Pets.byId[post.face] then post.face else nil)
	if pic then
		h.pic(face, pic, if post.face == "own" then starOf(post).finish else nil)
	else
		h.icon(face, post.face)
	end
	local name = Look.text(box, "Who", if small then 15 else 16, true)
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Position = UDim2.fromOffset(x + size + 9, at + 4)
	name.Size = UDim2.fromOffset(room - size - 12, 20)
	name.Text = post.who
	local kind = Look.text(box, "Kind", 13, true, if post.news then Palette.Yellow elseif post.tip then Palette.Yellow else Look.LILAC)
	kind.TextXAlignment = Enum.TextXAlignment.Left
	kind.Position = UDim2.fromOffset(x + size + 9, at + 23)
	kind.Size = UDim2.fromOffset(room - size - 12, 17)
	kind.Text = if post.news then "Just now, in this server" elseif post.tip then "Tip" elseif post.film == "tug" or post.film == "trout" or post.film == "chase" then "Cocoon fight" else "Snatch Island"
	at += size + 10

	local stage = Look.box(box, "Stage", UDim2.fromOffset(film.X, film.Y), if small then UDim2.fromOffset(0, 0) else UDim2.fromOffset(0, at), Look.NIGHTEST)
	stage.ClipsDescendants = true
	if small then
		Look.round(stage, 14)
	else
		at += film.Y
	end
	local item: Item
	local press = Instance.new("TextButton")
	press.Name = "Press"
	press.Text = ""
	press.AutoButtonColor = false
	press.BackgroundTransparency = 1
	press.Size = UDim2.fromScale(1, 1)
	press.ZIndex = 4
	press.Parent = stage
	-- (Twice, quickly: they like it.)
	press.Activated:Connect(function()
		local now = os.clock()
		if now - item.last < 0.4 then
			like(item, true)
			item.last = 0
		else
			item.last = now
		end
	end)
	local big = Look.heart(stage, "Big", 96, Look.WHITE)
	big.Position = UDim2.fromScale(0.5, 0.52)
	big.ZIndex = 5
	big.Visible = false

	local love = Instance.new("TextButton")
	love.Name = "Like"
	love.Text = ""
	love.AutoButtonColor = false
	love.BackgroundTransparency = 1
	love.Size = UDim2.fromOffset(46, 44)
	love.Position = UDim2.fromOffset(x - 6, at)
	love.Parent = box
	local heart = Look.heart(love, "Heart", 30, Look.FADED)
	heart.Position = UDim2.fromScale(0.5, 0.5)
	local by = Look.text(box, "By", 14, true)
	by.TextXAlignment = Enum.TextXAlignment.Left
	by.Position = UDim2.fromOffset(x + 42, at + 10)
	by.Size = UDim2.fromOffset(room - 44, 24)
	at += if small then 42 else 44

	at += para(box, "Says", fill(post.says, post), if small then 15 else 17, x, at, room, Look.WHITE) + 5
	for n, r in post.replies do
		local tag = Look.text(box, "Name" .. n, 13, true, Look.LILAC)
		tag.TextXAlignment = Enum.TextXAlignment.Left
		tag.Position = UDim2.fromOffset(x, at)
		tag.Size = UDim2.fromOffset(room, 18)
		tag.Text = fill(r[1], post)
		at += 17
		at += para(box, "Reply" .. n, fill(r[2], post), 14, x, at, room, Look.SOFT) + 4
	end
	local high = if small then math.max(film.Y, at) + 12 else at + 16
	box.Size = UDim2.fromOffset(wide, high)
	item = { post = post, at = y, high = high, box = box, stage = stage, wide = film.X / film.Y, heart = heart, by = by, big = big, popped = 9, last = 0, playing = nil }
	love.Activated:Connect(function()
		like(item, liked[post] ~= true)
	end)
	Look.tint(heart, if liked[post] then PINK else Look.FADED)
	by.Text = likedBy(post)
	return item
end

-- Everything there is, from the top.
local function lay()
	local h, s = host, list
	if not h or not s then
		return
	end
	for _, item in items do
		if item.playing then
			item.playing.stop()
		end
		item.box:Destroy()
	end
	table.clear(items)
	local y = 0
	local all: { Post } = {}
	for _, p in fresh do
		table.insert(all, p)
	end
	for _, p in POSTS do
		table.insert(all, p)
	end
	for k, p in all do
		local item = build(h, p, k, y)
		table.insert(items, item)
		y += item.high
	end
	s.CanvasSize = UDim2.fromOffset(0, y + 4)
end

function Gram.open(h: Host.Host)
	host = h
	local small = h.wide
	local back = Look.box(h.screen, "Back", UDim2.fromScale(1, 1), nil, Look.NIGHT)
	Look.shade(back, Color3.fromRGB(52, 40, 104), Look.NIGHTEST)
	-- (Its name goes beside the way back, in what the phone keeps for that.)
	local title = Look.text(h.screen, "Title", if small then 22 else 24, true)
	title.Text = "Petstagram"
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Position = UDim2.fromOffset(58, 0)
	title.Size = UDim2.fromOffset(160, 46)
	local s = Instance.new("ScrollingFrame")
	s.Name = "Feed"
	s.BackgroundTransparency = 1
	s.BorderSizePixel = 0
	s.Position = UDim2.fromOffset(0, 48)
	s.Size = UDim2.new(1, 0, 1, -48)
	s.ScrollingDirection = Enum.ScrollingDirection.Y
	s.ScrollBarThickness = 0
	s.Parent = h.screen
	list = s
	lay()
	s.CanvasPosition = Vector2.new(0, page)
end

-- Which one they're looking at: the one with the most of itself in the middle.
local function looking(): Item?
	local h, s = host, list
	if not h or not s then
		return nil
	end
	local middle = s.CanvasPosition.Y + (h.size.Y - 48) * 0.42
	for _, item in items do
		if middle < item.at + item.high then
			return item
		end
	end
	return items[#items]
end

function Gram.step(now: number, dt: number)
	local h, s = host, list
	if not h or not s then
		return
	end
	page = s.CanvasPosition.Y
	local on = looking()
	local top, foot = page - 40, page + h.size.Y
	for _, item in items do
		-- (A film's put together as it comes up, and taken down once it's gone by.)
		local near = item.at + item.high > top and item.at < foot
		if near and not item.playing then
			item.playing = Clips.play(item.post.film, item.stage, item.wide, starOf(item.post), h.wide)
			break -- (one a frame)
		elseif not near and item.playing and (item.at > foot + 500 or item.at + item.high < top - 500) then
			item.playing.stop()
			item.playing = nil
		end
	end
	if on and on.playing then
		on.playing.step(now, dt)
	end
	for _, item in items do
		if item.popped < 0.8 then
			item.popped += dt
			local x = item.popped
			local k = if x < 0.14 then x / 0.14 * 1.2 elseif x < 0.24 then 1.2 - (x - 0.14) * 2 elseif x < 0.62 then 1 else math.max(0, 1 - (x - 0.62) / 0.14)
			item.big.Size = UDim2.fromOffset(96 * k, 96 * k)
			item.big.Visible = x < 0.78
		end
	end
end

function Gram.close()
	for _, item in items do
		if item.playing then
			item.playing.stop()
		end
	end
	table.clear(items)
	host, list = nil, nil
end

-- Somebody here has hatched something worth showing (Home's news, which is what the server says happened).
function Gram.news(e: any)
	local pet = Pets.byId[e.id or ""]
	if not pet or not e.name then
		return
	end
	table.insert(fresh, 1, {
		who = "island.news", face = e.id, film = "dance", news = true, star = { id = e.id, finish = e.finish },
		says = e.name .. " just hatched a {pet}! Everybody act normal.", replies = { { "bandit", "where do they live" } },
	})
	while #fresh > NEWEST do
		table.remove(fresh)
	end
	-- (Not under somebody's finger: it's there the next time they open it.)
end
function Gram.peek()
	return { items = items, on = looking(), list = list, liked = liked, fresh = fresh }
end

return Gram
