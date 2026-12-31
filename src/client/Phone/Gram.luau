--!strict
-- Petstagram: what the pets, and the people who think they are pets, have been up to. A page of photos to
-- scroll through (Phone/Clips), that sit still until one's tapped, and then show what happened next. All of it
-- is written here, but for what's just happened to somebody in this server, which goes on top.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Pets = require(ReplicatedStorage.Shared.Pets)
local Look = require(script.Parent.Parent.UI.Look)
local Clips = require(script.Parent.Clips)
local Host = require(script.Parent.Host)
local Skin = require(script.Parent.Skin)

local Gram: any = { name = "Petstagram" }

local BAR = 48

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

-- (`grown`: its fur's all there. `rolling`: they've tapped it, and it's playing.)
type Item = { post: Post, at: number, high: number, box: Frame, stage: Frame, wide: number, heart: Frame, hollow: Frame, by: TextLabel, big: Frame, play: Frame, popped: number, last: number, playing: Clips.Playing?, grown: boolean, rolling: boolean }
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
	Look.tint(item.heart, if on then Skin.RED else Skin.WHITE)
	item.hollow.Visible = not on
	item.by.Text = likedBy(item.post)
	if on then
		item.popped = 0
		item.big.Visible = true
		if host then
			host.sound("pop", { pitch = 1.25 })
		end
	end
end

local function roll(item: Item, on: boolean)
	item.rolling = on
	item.play.Visible = not on
	if not on and item.playing then
		item.playing.still()
	end
end

local function build(h: Host.Host, post: Post, k: number, y: number): Item
	local wide = h.size.X
	local small = h.wide
	local box = Look.box(list :: any, "Post" .. k, UDim2.fromOffset(wide, 10), UDim2.fromOffset(0, y))
	local pad = 12
	-- On its side there's the photo, and what's said beside it; standing up, one under the other.
	local film = if small then Vector2.new(math.floor(wide * 0.5), h.size.Y - BAR - 10) else Vector2.new(wide, math.floor(wide * 1.06))
	local x, room = if small then film.X + 14 else pad, if small then wide - film.X - 26 else wide - pad * 2
	local at = 0

	-- Who.
	local size = 36
	local face = Look.box(box, "Face", UDim2.fromOffset(size, size), UDim2.fromOffset(x, at + 8), Skin.LINE)
	Look.round(face, -1)
	local pic: string? = if post.face == "own" then starOf(post).id else (if Pets.byId[post.face] then post.face else nil)
	if pic then
		h.pic(face, pic, if post.face == "own" then starOf(post).finish else nil)
	else
		h.icon(face, post.face)
	end
	local name = Skin.text(box, "Who", 15, "ExtraBold")
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Position = UDim2.fromOffset(x + size + 10, at + 7)
	name.Size = UDim2.fromOffset(room - size - 12, 20)
	name.Text = post.who
	local kind = Skin.text(box, "Kind", 13, "Medium", if post.news or post.tip then Skin.AMBER else Skin.GREY)
	kind.TextXAlignment = Enum.TextXAlignment.Left
	kind.Position = UDim2.fromOffset(x + size + 10, at + 26)
	kind.Size = UDim2.fromOffset(room - size - 12, 17)
	kind.Text = if post.news then "Just now, in this server" elseif post.tip then "Tip" elseif post.film == "tug" or post.film == "trout" or post.film == "chase" then "The arena" else "Cocoon Island"
	at += size + 16

	local stage = Look.box(box, "Stage", UDim2.fromOffset(film.X, film.Y), if small then UDim2.fromOffset(0, 0) else UDim2.fromOffset(0, at), Skin.CARD)
	stage.ClipsDescendants = true
	if not small then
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
	-- (Once, and it plays, or stops. Twice, quickly: they like it.)
	press.Activated:Connect(function()
		local now = os.clock()
		if now - item.last < 0.4 then
			like(item, true)
			item.last = 0
			if not item.rolling then
				roll(item, true)
			end
		else
			item.last = now
			roll(item, not item.rolling)
		end
	end)
	local play = Look.box(stage, "Play", UDim2.fromOffset(34, 34), UDim2.new(1, -10, 1, -10), Skin.BLACK, 0.45)
	play.AnchorPoint = Vector2.new(1, 1)
	play.ZIndex = 3
	Look.round(play, -1)
	Skin.mark(play, "play", 14)
	local big = Look.heart(stage, "Big", 96, Skin.WHITE)
	big.Position = UDim2.fromScale(0.5, 0.5)
	big.ZIndex = 5
	big.Visible = false

	local love = Instance.new("TextButton")
	love.Name = "Like"
	love.Text = ""
	love.AutoButtonColor = false
	love.BackgroundTransparency = 1
	love.Size = UDim2.fromOffset(46, 44)
	love.Position = UDim2.fromOffset(x - 10, at)
	love.Parent = box
	local heart = Look.heart(love, "Heart", 30, Skin.WHITE)
	heart.Position = UDim2.fromScale(0.5, 0.5)
	-- (Only the line of one, until they like it.)
	local hollow = Look.heart(love, "Hollow", 23, Skin.BLACK)
	hollow.Position = UDim2.fromScale(0.5, 0.5)
	hollow.ZIndex = 2
	local by = Skin.text(box, "By", 14, "Bold")
	by.TextXAlignment = Enum.TextXAlignment.Left
	by.Position = UDim2.fromOffset(x + 38, at + 10)
	by.Size = UDim2.fromOffset(room - 40, 24)
	at += 44

	at += Skin.said(box, "Says", post.who, fill(post.says, post), 15, x, at, room) + 6
	for n, r in post.replies do
		at += Skin.said(box, "Reply" .. n, fill(r[1], post), fill(r[2], post), 14, x, at, room, Skin.GREY) + 5
	end
	local high = if small then math.max(film.Y, at) + 10 else at + 12
	local line = Look.box(box, "Under", UDim2.fromOffset(wide, 1), UDim2.fromOffset(0, high - 1), Skin.LINE)
	line.Visible = not small
	box.Size = UDim2.fromOffset(wide, high)
	item = { post = post, at = y, high = high, box = box, stage = stage, wide = film.X / film.Y, heart = heart, hollow = hollow, by = by, big = big, play = play, popped = 9, last = 0, playing = nil, grown = false, rolling = false }
	love.Activated:Connect(function()
		like(item, liked[post] ~= true)
	end)
	Look.tint(heart, if liked[post] then Skin.RED else Skin.WHITE)
	hollow.Visible = not liked[post]
	by.Text = likedBy(post)
	return item
end

local queue: { Post } = {} -- those still to be put at the foot of it, the next one first
-- Puts the next one at the foot. Returns how far down it all goes now.
local function more(): number
	local h, s, last = host, list, items[#items]
	local y = if last then last.at + last.high else 0
	if h and s and #queue > 0 then
		local item = build(h, table.remove(queue, 1) :: Post, #items + 1, y)
		table.insert(items, item)
		y += item.high
		s.CanvasSize = UDim2.fromOffset(0, y + 4)
	end
	return y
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
	local all: { Post } = {}
	for _, p in fresh do
		table.insert(all, p)
	end
	for _, p in POSTS do
		table.insert(all, p)
	end
	table.clear(queue)
	for _, p in all do
		table.insert(queue, p)
	end
	-- (As far as they can see. The rest come one after another, before they get there: more.)
	local y = 0
	while #queue > 0 and y < page + h.size.Y + 100 do
		y = more()
	end
end

function Gram.open(h: Host.Host)
	host = h
	Look.box(h.screen, "Back", UDim2.fromScale(1, 1), nil, Skin.BLACK)
	-- (Its name goes beside the way back, in what the phone keeps for that.)
	local title = Skin.text(h.screen, "Title", 21, "ExtraBold")
	title.Text = "Petstagram"
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Position = UDim2.fromOffset(54, 2)
	title.Size = UDim2.fromOffset(130, 46)
	local s = Instance.new("ScrollingFrame")
	s.Name = "Feed"
	s.BackgroundTransparency = 1
	s.BorderSizePixel = 0
	s.Position = UDim2.fromOffset(0, BAR)
	s.Size = UDim2.new(1, 0, 1, -BAR)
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
	local middle = s.CanvasPosition.Y + (h.size.Y - BAR) * 0.42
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
		-- (A photo's put together before it comes up, and taken down once it's gone by.)
		local near = item.at + item.high > top and item.at < foot + 260
		if near and not item.playing then
			item.playing = Clips.play(item.post.film, item.stage, item.wide, starOf(item.post), h.wide, h.touch)
			item.grown = false
			break -- (one a frame)
		elseif not near and item.playing and (item.at > foot + 700 or item.at + item.high < top - 500) then
			item.playing.stop()
			item.playing = nil
			roll(item, false)
		end
	end
	-- (A fiftieth of a second is a frame dropped: this has a tenth of that, on the one they're looking at first.)
	local began = os.clock()
	while #queue > 0 and os.clock() - began < 0.002 do
		more()
	end
	local function grow(item: Item)
		local p = item.playing
		while p and not item.grown and os.clock() - began < 0.002 do
			item.grown = p.grow()
		end
	end
	if on then
		grow(on)
	end
	for _, item in items do
		grow(item)
		local p = item.playing
		if item.rolling and p then
			if item ~= on or p.step(now, dt) then
				roll(item, false)
			end
		end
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
