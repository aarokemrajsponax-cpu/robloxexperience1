--!strict
-- What the computer players say: a few words in a bubble over their heads, at the moments that matter to
-- whoever's looking. They're coming for you, they've got yours, you've got theirs, they're down. Each has a
-- voice of its own to go with how it plays (Config.Bots.cast), so there's somebody to beat, and not just
-- something. Never more than two at a time, never the same words twice running, and only near enough to read.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Palette = require(ReplicatedStorage.Shared.Palette)
local Look = require(script.Parent.Parent.UI.Look)

local Banter = {}

-- hunt: after you. got: took yours. lost: you took theirs. out: you knocked them out. idle: you're just
-- standing there. gang: here with their friends. beaten: and it didn't work. fumble: dropped it, all by himself.
export type When = "hunt" | "got" | "lost" | "out" | "idle" | "gang" | "beaten" | "fumble"
local SAYS: { [string]: { [string]: { string } } } = {
	["Bot Pip"] = {
		hunt = { "Sorry sorry sorry!", "Eep! Give it!" }, got = { "I GOT IT?!", "Don't chase me!" },
		lost = { "NOOO! My egg!", "I knew it!" }, out = { "Ow ow ow!", "Not the face!" },
	},
	["Bot Mo"] = {
		hunt = { "That's MINE.", "Hand it over." }, got = { "Too easy.", "Thanks, rookie." },
		lost = { "You'll pay for that.", "HEY!" }, out = { "Lucky shot.", "This isn't over." },
	},
	["Bot Zuzu"] = {
		hunt = { "Don't make me come down there.", "Ooh, shiny!" }, got = { "Up we go!", "Mine now, tra la!" },
		lost = { "How rude!", "I was HOLDING that!" }, out = { "My HAT!", "Down I go!" },
	},
	["Bot Taz"] = {
		hunt = { "FIGHT ME!", "RAAAAH!" }, got = { "HAHA! WEAK!", "TAZ WINS!" },
		lost = { "OH, IT'S ON!", "RAAAAH!" }, out = { "GOOD HIT!", "AGAIN! AGAIN!" },
	},
	["Bot Fig"] = {
		hunt = { "*yawn* ...gimme.", "You woke me up." }, got = { "Now it's my pillow.", "Zzz... mine." },
		lost = { "Five more minutes!", "Aww, man." }, out = { "Finally, a nap.", "Zzz..." },
	},
	["Bot Lulu"] = {
		hunt = { "Ew. Give me that one.", "I have better taste." }, got = { "It matches my bow!", "Ugh, FINALLY." },
		lost = { "Do you know who I AM?", "Excuse me?!" }, out = { "My BOW!", "So rude!" },
	},
	["Bot Oz"] = {
		hunt = { "Watch closely...", "Pick a card!" }, got = { "TA-DA!", "And it's gone!" },
		lost = { "That's not in the act!", "How'd you do that?!" }, out = { "*poof*", "Bad trick!" },
	},
	["Bot Kevin"] = {
		hunt = { "Psst. Nice egg.", "Don't mind me..." }, got = { "Hehe. Bye!", "Kevin strikes again!" },
		lost = { "That's MY job!", "Hey! Thief!" }, out = { "Worth it.", "Tell my trout..." },
	},
}
local ANY: { [string]: { string } } = {
	hunt = { "Give me that!" }, got = { "Mine now!" }, lost = { "HEY!" }, out = { "Oof!" },
	idle = { "You asleep?", "BONK! Wake up!", "Free hits!", "Hellooo?" },
	gang = { "GET THEM!", "All together!", "Surround them!" },
	fumble = { "Butterfingers!", "My shoelace!", "Oops. Oh no.", "I MEANT to do that." },
	beaten = { "How?!", "They're too good!", "Run away!" },
}

local LONG = 2.1 -- seconds one's up
local AGAIN = 3.5 -- before the same one says anything else
local MOST = 2
type Bubble = { gui: BillboardGui, scale: UIScale, name: string, born: number }
local up: { Bubble } = {}
local spokeAt: { [string]: number } = {}
local lastWords: { [string]: string } = {}
local random = Random.new()

local folder: Folder? = nil
local function stage(): Folder
	local f = folder
	if f and f.Parent then
		return f
	end
	local new = Instance.new("Folder")
	new.Name = "Banter"
	new.Parent = Workspace
	folder = new
	return new
end

local function gone(k: number)
	up[k].gui:Destroy()
	table.remove(up, k)
end

-- Says something, if there's somebody of that name with something to say. True if it did.
function Banter.say(name: string, head: BasePart?, when: When, now: number): boolean
	local own = SAYS[name]
	if not own or not head or now - (spokeAt[name] or -math.huge) < AGAIN then
		return false
	end
	-- (What's just happened matters more than what was said before it.)
	if #up >= MOST then
		gone(1)
	end
	local lines = own[when] or ANY[when]
	local text = lines[random:NextInteger(1, #lines)]
	if text == lastWords[name] and #lines > 1 then
		text = lines[table.find(lines, text) :: number % #lines + 1]
	end
	spokeAt[name], lastWords[name] = now, text
	local g = Instance.new("BillboardGui")
	g.Name = "Banter"
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.Size = UDim2.fromOffset(#text * 9.6 + 34, 46)
	-- (Over their name and health.)
	g.StudsOffsetWorldSpace = Vector3.new(0, 5.4, 0)
	g.SizeOffset = Vector2.new(0, 0.5)
	g.AlwaysOnTop = true
	g.LightInfluence = 0
	g.MaxDistance = 90
	g.Adornee = head
	local body = Look.box(g, "Bubble", UDim2.new(1, -8, 0, 32), UDim2.fromOffset(4, 3), Look.WHITE)
	Look.round(body, 14)
	Look.edge(body, Look.INK, 2.5)
	-- (Its tail: a square on its corner, tucked under it.)
	local tail = Look.box(g, "Tail", UDim2.fromOffset(12, 12), UDim2.new(0.5, -6, 0, 28), Look.WHITE)
	tail.Rotation = 45
	Look.edge(tail, Look.INK, 2.5)
	tail.ZIndex, body.ZIndex = 1, 2
	local t = Look.text(body, "Text", 18, true, if when == "hunt" or when == "gang" then Palette.shade(Palette.Red, -0.25) else Look.INK)
	t.Size = UDim2.fromScale(1, 1)
	t.Text = text
	t.TextTruncate = Enum.TextTruncate.None
	local s = Instance.new("UIScale")
	s.Scale = 0.05
	s.Parent = body
	g.Parent = stage()
	table.insert(up, { gui = g, scale = s, name = name, born = now })
	return true
end

function Banter.step(now: number)
	for k = #up, 1, -1 do
		local b = up[k]
		local t = now - b.born
		if t >= LONG then
			gone(k)
		else
			local x = math.clamp(t / 0.22, 0, 1) - 1
			b.scale.Scale = math.max(0.05, 1 + 2.7 * x ^ 3 + 1.7 * x ^ 2)
		end
	end
end
function Banter.clear()
	for k = #up, 1, -1 do
		gone(k)
	end
	table.clear(spokeAt)
end

-- (For tests.)
Banter.SAYS, Banter.ANY = SAYS, ANY
function Banter.peek(): { Bubble }
	return up
end

return Banter
