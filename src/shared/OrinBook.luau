--!strict
-- Everything Orin says, and when he may say it. Words only: client/Controllers/Orin decides the
-- moment, client/UI/Talk shows them, and the server keeps the names in NOTES that a player has heard.
--
-- In a line, {like this} is filled in by the screen: {opens} when her gate opens next, {in} how long
-- until then, {left} how long it stays open, {cost} what going in costs, {pet} a pet, {pad} what's
-- waiting on the pad.

local Config = require(script.Parent.Config)
local Economy = require(script.Parent.Economy)
local Ideas = require(script.Parent.Ideas)

local Book = {}

-- `mood`: his face. `act`: something he does as he says it. `reply`: what the player answers, on the
-- button that goes on to the next line.
export type Line = { say: string, mood: string?, act: string?, reply: string? }
export type Topic = { id: string, ask: string, lines: { Line } }
-- `have`: how far a player has got; it opens at `need`, and until then `hint` says how.
export type Chapter = { id: string, ask: string, hint: string, need: number, have: (save: any) -> number, lines: { Line } }
export type Tip = { id: string, when: ((save: any, c: Now) -> boolean)?, line: Line }
export type Now = { pad: number, open: boolean, beaten: boolean }

---------------------------------------------------------------------------------------------------
-- The first minutes: each said once, when it's needed, and short enough to read on the run. What to do is
-- always on the screen as well; this is him being there.
---------------------------------------------------------------------------------------------------
Book.LESSONS = {
	hello = {
		{ say = "HEY! That raccoon's got your cocoon! Get him!", mood = "Happy", act = "Urgent" },
	},
	ready = {
		{ say = "Nice one! I'm Orin. Want more of those? Press PLAY!", mood = "Happy", act = "Cheer" },
	},
	-- (PLAY's there, and they'd sooner not. Twice, and then he leaves it.)
	nudge1 = {
		{ say = "It's a quick one! Grab a cocoon, hang on till zero, keep it.", mood = "Happy", act = "Cheer" },
	},
	nudge2 = {
		{ say = "No rush. Have a look round! PLAY will still be there.", mood = "Wink", act = "Nod" },
	},
	pad = {
		{ say = "Your first pet! It makes money, all day long.", mood = "Happy", act = "Cheer" },
		{ say = "There's some on the green pad already. It's all yours.", mood = "Happy", act = "Point" },
	},
	train = {
		{ say = "That's enough for a workout. Come and have a go at this!", mood = "Wink", act = "Point" },
	},
	-- (He never gets to the end of this one: Controllers/Practice.)
	prize = {
		{ say = "Four stars! One more, and this beauty is all y...", mood = "Happy", act = "Point" },
	},
	-- (All five: they've beaten the raccoon.)
	done = {
		{ say = "You beat him! Then the Rare one's yours. Go on, open it!", mood = "Happy", act = "Cheer" },
	},
	-- (Home from their first battle.)
	backWon = {
		{ say = "You won one! It's ready already. Let's see who's in there!", mood = "Happy", act = "Cheer" },
	},
	backLost = {
		{ say = "So close! Nearly everybody drops their first one.", mood = "Happy", act = "Nod" },
		{ say = "And look, this one's still yours. Open it!", mood = "Wink", act = "Point" },
	},
	backNone = {
		{ say = "Good try! It's easier if you grab one early, and run.", mood = "Happy", act = "Nod" },
		{ say = "You've still got your own one. Open it!", mood = "Wink", act = "Point" },
	},
	-- (Home from their second: the guide's over.)
	free = {
		{ say = "Look at you, right at home up there already.", mood = "Happy", act = "Cheer" },
		{ say = "Go where you like, do what you like. I'm around if you want me.", mood = "Wink", act = "Wave" },
	},
	skipped = {
		{ say = "You know your way around! Come and find me if you get stuck.", mood = "Wink", act = "Wave" },
	},
	-- (For somebody who was here before he was.)
	old = {
		{ say = "Oh, hi! I'm Orin. I help people round here get stronger.", mood = "Happy", act = "Wave" },
		{ say = "You're doing great already. If you want a tip, or a story, come and talk to me.", mood = "Wink", act = "Nod" },
	},
	queue = {
		{ say = "All ten nests are full, so that one's waiting its turn. It'll start by itself.", mood = "Calm", act = "Nod" },
	},
	gate = {
		{ say = "That's her gate. Vespera, the Hollow Monarch.", mood = "Worried", act = "Sad" },
		{ say = "She's... my cousin. I can't go in there. Not yet.", mood = "Worried" },
		{ say = "If you're going, train first. And take your friends. Please.", mood = "Calm", act = "Nod" },
	},
} :: { [string]: { Line } }

---------------------------------------------------------------------------------------------------
-- Round the buttons down the left of the screen, for whoever asks him to (client/Controllers/Tour): a few
-- words by each, and a few more in the menu it opens, beside the part of it named in `at`
---------------------------------------------------------------------------------------------------
Book.TOUR = {
	{ menu = "Pets", press = "Your pets live in here. Press it!", inside = "They earn all day. Level them up here!", at = "Picked/Upgrade" },
	{ menu = "Goals", press = "Three little jobs, every day.", inside = "Do all three and win a cocoon!", at = "Gift" },
	{ menu = "Weapons", press = "Time for a better weapon?", inside = "Pick one, then get it right here.", at = "Stage/Get" },
	{ menu = "Abilities", press = "Tricks for the arena!", inside = "You can carry four of these at once.", at = "Shelf/Dash" },
	{ menu = "Style", press = "Trails and auras. So shiny!", inside = "That's you! They're just for looks.", at = "Stage/Art" },
	{ menu = "Shop", press = "Extras, for Robux.", inside = "Just extras. You don't need them to win!" },
} :: { { menu: string, press: string, inside: string?, at: string? } }
-- The short way round them, for somebody new, as they turn up (Shared/First): nothing to press, a couple of
-- seconds by each, and on to the next by himself.
Book.QUICK = {
	{ menu = "Pets", say = "Your PETS! Level them up in here." },
	{ menu = "Goals", say = "GOALS! Three jobs a day, for a free cocoon." },
	{ menu = "Weapons", say = "WEAPONS! Hit them way harder." },
	{ menu = "Abilities", say = "ABILITIES! Secret tricks for battle." },
	{ menu = "Style", say = "STYLE! Trails and auras. Show off!" },
	{ menu = "Shop", say = "The SHOP. Extras, for Robux." },
	{ menu = "Codes", say = "CODES! Got one? Free stuff in here." },
	{ menu = "Phone", say = "Your PHONE! Games to play any time." },
} :: { { menu: string, say: string } }
Book.TOUR_END = "That's it! Now go win a cocoon. I'm close by if you're stuck."

---------------------------------------------------------------------------------------------------
-- Talking to him
---------------------------------------------------------------------------------------------------
Book.GREET = {
	{ say = "Hey! What do you need?", mood = "Happy", act = "Wave" },
	{ say = "There you are! What's on your mind?", mood = "Happy", act = "Wave" },
	{ say = "Oh! You scared me. In a nice way. What's up?", mood = "Wink", act = "Wave" },
	{ say = "I was just thinking about cocoons. I'm always thinking about cocoons.", mood = "Happy", act = "Think" },
} :: { Line }
Book.GREET_OPEN = { say = "Her gate's open right now. Are you thinking of going in?", mood = "Worried", act = "Urgent" } :: Line
Book.GREET_WON = { say = "You faced her today, and you won. I still can't believe it.", mood = "Happy", act = "Nod" } :: Line
-- (Two or three battles gone wrong; and somebody he has known for a good while.)
Book.GREET_HARD = {
	{ say = "Rough few battles? It happens to everybody. What can I do?", mood = "Calm", act = "Nod" },
	{ say = "Hey. They're not going easy on you up there, are they? Want a tip?", mood = "Calm", act = "Wave" },
} :: { Line }
Book.GREET_OLD = {
	{ say = "Look who it is. What can I do for you?", mood = "Wink", act = "Wave" },
	{ say = "You again! Good. It's never dull when you're about.", mood = "Happy", act = "Wave" },
} :: { Line }
-- (Somebody who goes after people, and somebody who holds on to what they've got: Mind.way.)
Book.GREET_WAY = {
	hunter = { { say = "Here comes trouble! Whose cocoon was it this time?", mood = "Wink", act = "Wave" }, { say = "The bots saw you coming home and hid. What's up?", mood = "Wink", act = "Wave" } },
	keeper = { { say = "Look who it is! Nobody holds on like you do. What's up?", mood = "Happy", act = "Wave" }, { say = "Hey, safe hands! What can I do for you?", mood = "Happy", act = "Wave" } },
} :: { [string]: { Line } }
Book.MORE = { say = "Anything else?", mood = "Happy" } :: Line
-- Somebody still in their first few minutes: one plain question, and only what somebody new would ask.
Book.NEW = { say = "Hey! What do you want to know?", mood = "Happy", act = "Wave" } :: Line
Book.NEXT = { -- what to do now, by the step they're on; and last, once there's only the elevator left
	{ { say = "Your first cocoon's opening! It's on the stand just inside, on your right.", mood = "Happy", act = "Point" }, { say = "Follow the big yellow arrows, then open it.", mood = "Wink" } },
	{ { say = "Your pet's already making money! It piles up on the green pad outside.", mood = "Happy", act = "Point" }, { say = "Step on the pad and it's yours.", mood = "Wink" } },
	{ { say = "Hit the punching bag! It's on the left wall of your base.", mood = "Happy", act = "Point" }, { say = "The stronger you are, the easier it is to keep what's yours.", mood = "Wink" } },
	{ { say = "Something's about to go wrong. I can feel it in my feelers.", mood = "Worried", act = "Think" }, { say = "Stay close to that cocoon, and be ready to swing!", mood = "Worried", act = "Point" } },
	{ { say = "Press the big PLAY button! It takes you up to your first battle.", mood = "Happy", act = "Point" }, { say = "Grab a cocoon up there and hold on till the clock hits zero. Just like the raccoon!", mood = "Wink" } },
} :: { { Line } }
Book.ASKED = {
	{ id = "win", ask = "How do I win?", lines = {
		{ say = "Run up to a cocoon and grab it. Then don't let go!", mood = "Happy", act = "Cheer" },
		{ say = "Somebody else has it? Hit them till they drop it, then take it.", mood = "Wink" },
		{ say = "Whoever's holding it when the clock hits zero takes it home.", mood = "Happy" },
	} },
	{ id = "money", ask = "How do I get money?", lines = {
		{ say = "Your pets make it for you, all the time. Pick it up from the pad outside your base.", mood = "Happy" },
		{ say = "More pets, more money. And every round you play pays you too!", mood = "Wink" },
	} },
	{ id = "cocoon", ask = "What's in a cocoon?", lines = {
		{ say = "A pet! The rarer the cocoon, the better the pet.", mood = "Happy", act = "Cheer" },
		{ say = "Win one and it opens on a stand in your base. You've got ten stands!", mood = "Happy" },
	} },
	{ id = "spend", ask = "What do I spend it on?", lines = {
		{ say = "Training machines first. They make you faster, stronger and harder to rob.", mood = "Calm", act = "Think" },
		{ say = "Then a better weapon, and abilities. The buttons are on the left of your screen.", mood = "Wink" },
	} },
} :: { Topic }
Book.ABOUT_HER = { say = "...You want to know about her?", mood = "Worried", act = "Sad" } :: Line
Book.HELP = { say = "Sure! What do you want to know about?", mood = "Happy", act = "Nod" } :: Line
Book.BYE = {
	{ say = "Good luck out there!", mood = "Happy", act = "Wave" },
	{ say = "Go get 'em. And hold on tight!", mood = "Wink", act = "Wave" },
} :: { Line }

Book.TOPICS = {
	{ id = "base", ask = "My base", lines = {
		{ say = "This is your home. Your pets, your nests and your machines are all in here.", mood = "Happy" },
		{ say = "You start with room for six pets. More room is in the Pets menu.", mood = "Calm" },
	} },
	{ id = "training", ask = "Training", lines = {
		{ say = "Treadmill: you run faster. Pull-up bar: you carry faster and shove further.", mood = "Calm" },
		{ say = "Punching bag: your weapon hits harder. Grip trainer: it's harder to knock a cocoon loose.", mood = "Calm" },
		{ say = "Each goes up to level 100, and every tenth level brings a cocoon!", mood = "Wink" },
		{ say = "All four at level 10? Then you can evolve, and all your pets earn more. Look under Goals.", mood = "Curious", act = "Think" },
	} },
	{ id = "elevator", ask = "The elevator", lines = {
		{ say = "It goes up to the arena. A ride costs $" .. Config.Economy.ride .. ", and it's free if you can't pay.", mood = "Happy" },
		{ say = "There are three arenas up there, and they take turns. The Observatory is my favourite.", mood = "Happy" },
		{ say = "Most rounds have a twist, too. Read it before the start!", mood = "Curious" },
		{ say = "The bots learn from you! The better you get, the better they get. Tougher ones pay more.", mood = "Wink" },
		{ say = "You get paid for every round, even the ones you lose. So go up often!", mood = "Wink" },
	} },
	{ id = "cocoons", ask = "Cocoons", lines = {
		{ say = "Grab one and hold on until zero. The last one holding it wins it.", mood = "Happy" },
		{ say = "Every cocoon is its own fight, so if you lose one, go for another.", mood = "Calm" },
		{ say = "Whatever you win is sent to your base. Ten can open at the same time.", mood = "Happy" },
	} },
	{ id = "pets", ask = "Pets", lines = {
		{ say = "Every pet on show earns money, even a little while you're away.", mood = "Happy" },
		{ say = "Rarer cocoons hatch better pets. Now and then one comes out golden, or even starlit!", mood = "Wink" },
		{ say = "You can level them up in the Pets menu, and pick one to walk with you.", mood = "Happy" },
		{ say = "Three of the same? Fuse them. Three plain make a golden one, three golden a starlit one!", mood = "Wink", act = "Nod" },
	} },
	{ id = "abilities", ask = "Abilities", lines = {
		{ say = "You can carry four. After you use one, it needs a rest before it works again.", mood = "Calm" },
		{ say = "Try one that helps you grab and one that helps you hold. That's what I'd do.", mood = "Wink" },
	} },
} :: { Topic }

---------------------------------------------------------------------------------------------------
-- Him and Vespera: told a little at a time, as he gets to know them
---------------------------------------------------------------------------------------------------
Book.STORY = {
	{ id = "who", ask = "Who's Vespera?", hint = "", need = 0, have = function()
		return 0
	end, lines = {
		{ say = "Vespera? ...She's my cousin.", mood = "Worried", act = "Sad", reply = "Your cousin?!" },
		{ say = "We grew up together. Everybody said we were like two wings.", mood = "Calm", reply = "So what happened?" },
		{ say = "That's a longer story. Win a few cocoons first, then ask me again.", mood = "Calm", act = "Nod" },
	} },
	{ id = "happened", ask = "What happened?", hint = "Win 3 cocoons", need = 3, have = function(save)
		return save.won
	end, lines = {
		{ say = "There's a light in this world. It's in every cocoon. She and I used to guard it.", mood = "Calm", reply = "Guard it from who?" },
		{ say = "Anyone who'd take it. One night, somebody very nearly did.", mood = "Worried", reply = "What did you do?" },
		{ say = "I said: let's help everyone get strong. Then nobody can ever take it from them.", mood = "Calm", reply = "And Vespera?" },
		{ say = "She said people can't be trusted with it. One pair of hands should hold it all. Hers.", mood = "Worried", act = "Sad" },
	} },
	{ id = "hollow", ask = 'Why "Hollow"?', hint = "Open 10 cocoons", need = 10, have = function(save)
		return save.opened
	end, lines = {
		{ say = "Because of what she did next. She took the light, and put it where her heart was.", mood = "Worried", act = "Sad", reply = "That's awful." },
		{ say = "It made her stronger than anyone. But there's nothing left in there except the light.", mood = "Worried", reply = "Did you try to stop her?" },
		{ say = "I held on to her sleeve and begged. She said I'd picked strangers over my own family.", mood = "Worried", act = "Sad", reply = "So you're enemies now?" },
		{ say = "...She thinks so. She shut that gate, and she's never forgiven me.", mood = "Worried" },
	} },
	{ id = "fallen", ask = "I beat her.", hint = "Beat her once", need = 1, have = function(save)
		return save.vespera.wins
	end, lines = {
		{ say = "I saw the lights go out over there. Is she... is she okay?", mood = "Worried", act = "Urgent", reply = "She'll be back." },
		{ say = "She always is. Did she say anything, when she fell?", mood = "Worried", reply = '"Until tomorrow."' },
		{ say = "...That's what she used to say to me. Every night, when we shut the garden.", mood = "Worried", act = "Sad", reply = "Maybe she remembers." },
		{ say = "Maybe. Don't tell her I asked.", mood = "Calm" },
	} },
	{ id = "miss", ask = "Do you miss her?", hint = "Beat her 3 times", need = 3, have = function(save)
		return save.vespera.wins
	end, lines = {
		{ say = "Every day. See the butterfly on my coat? She sewed it on. It's a bit crooked.", mood = "Calm", reply = "It's nice." },
		{ say = "I used to want to be right. Now I'd just like my cousin back.", mood = "Worried", act = "Sad", reply = "Come in with us!" },
		{ say = "Not yet. But the last time she fell, the light in her chest flickered. I saw it from here.", mood = "Curious", act = "Think", reply = "What does that mean?" },
		{ say = "I don't know. But one of these nights, I'm going through that gate with you.", mood = "Calm", act = "Nod" },
	} },
} :: { Chapter }

-- (Not part of the story: always there to ask.)
Book.BEAT = {
	{ say = "Maybe. But don't underestimate her. She's far stronger than she looks.", mood = "Worried", act = "Think", reply = "What should I do?" },
	{ say = "Train first, fill all four ability slots, and bring people. She's hard to face alone.", mood = "Calm", reply = "Anything else?" },
	{ say = "Pink on the floor means move. Gold means stand in it, together.", mood = "Calm", act = "Point", reply = "And if she takes my light?" },
	{ say = "Swing just as it comes back at you. It was never hers.", mood = "Happy", act = "Cheer" },
} :: { Line }
Book.BEAT_OPEN = { say = "Her gate's open for another {left}. It costs {cost} to go in.", mood = "Worried", act = "Urgent" } :: Line
Book.BEAT_SHUT = { say = "Her gate's sealed. It opens at {opens}, in {in}.", mood = "Calm" } :: Line

-- He's asked them whether they'd like to fight her (Shared/Ideas), and either answer's a good one.
Book.HER_YES = { { say = "Brave! Follow the lights to her gate. There's no hurry.", mood = "Happy", act = "Point" } } :: { Line }
Book.HER_NO = { { say = "Alright. Perhaps another time.", mood = "Happy", act = "Nod" } } :: { Line }

-- When there's a new part of it to tell.
Book.CALL = { say = "Hey... you asked me about Vespera. I can tell you a bit more, if you like.", mood = "Calm", act = "Think" } :: Line

---------------------------------------------------------------------------------------------------
-- What he says by himself
---------------------------------------------------------------------------------------------------
Book.EVENT = {
	soon = { { say = "Do you feel that? Her gate opens in {in}. Get ready!", mood = "Worried", act = "Urgent" } },
	-- (The first time she wakes with them there.)
	first = {
		{ say = "Wait... do you feel that? Her gate's opening.", mood = "Worried", act = "Urgent" },
		{ say = "Vespera's here. I can't run from what happened forever.", mood = "Worried", act = "Sad" },
		{ say = "Are you ready? Let's show her that power isn't everything!", mood = "Happy", act = "Cheer" },
	},
	open = {
		{ say = "She's awake! Get everyone together. This is it!", mood = "Worried", act = "Urgent" },
		{ say = "Her gate's open! Go on, before she shuts it again!", mood = "Worried", act = "Urgent" },
		{ say = "That's her music. Are you going in? Be careful, okay?", mood = "Worried", act = "Urgent" },
	},
	gateShut = { { say = "It's quiet in there. She wakes in {in}.", mood = "Calm" } },
	gateOpen = { { say = "She's awake. Are all four ability slots full?", mood = "Worried", act = "Urgent" } },
	firstBeat = {
		{ say = "You did it. You actually did it!", mood = "Happy", act = "Cheer" },
		{ say = "She'll be back tomorrow. But tonight the garden's quiet. Thank you.", mood = "Calm", act = "Nod" },
	},
	beat = {
		{ say = "You beat her again! How do you DO that?", mood = "Happy", act = "Cheer" },
		{ say = "She fell! Power isn't everything. I keep telling her.", mood = "Happy", act = "Cheer" },
		{ say = "Everyone saw the lights go out. You're a hero round here!", mood = "Happy", act = "Cheer" },
	},
	lost = {
		{ say = "You walked in there and faced her. Most people don't. I'm proud of you.", mood = "Calm", act = "Nod" },
		{ say = "She got you this time. Train a bit, bring a friend, and try again.", mood = "Calm", act = "Nod" },
		{ say = "You're back! Good. Nobody beats her without falling a few times first.", mood = "Happy", act = "Nod" },
	},
} :: { [string]: { Line } }

Book.WON = {
	{ say = "You held on! That one's all yours.", mood = "Happy", act = "Cheer" },
	{ say = "Did you see their faces? Great holding!", mood = "Wink", act = "Cheer" },
} :: { Line }
Book.WON_WAY = {
	hunter = { { say = "You went and TOOK that one. Remind me never to hold anything near you.", mood = "Wink", act = "Cheer" }, { say = "They'll be checking behind them next time. Lovely work!", mood = "Wink", act = "Cheer" } },
	keeper = { { say = "They tried everything, and you still didn't let go!", mood = "Happy", act = "Cheer" }, { say = "Safest hands on the island. That's what I tell everybody.", mood = "Happy", act = "Cheer" } },
} :: { [string]: { Line } }
-- Something's just gone wrong, and it shows (client/Controllers/Body): what was rotten about it, said first, and then
-- something nice to do that isn't another battle. Never what they should have done.
Book.CROSS = {
	robbed = { { say = "They had that off you right at the end. That's rotten.", mood = "Calm", act = "Nod" }, { say = "Oof. You had it, and they took it. I'd be cross too.", mood = "Calm", act = "Nod" } },
	out = { { say = "Knocked flat, that late on? That's just bad luck.", mood = "Calm", act = "Nod" }, { say = "Ouch! That was a nasty one. Are you alright?", mood = "Worried", act = "Nod" } },
	lost = { { say = "Not your best run, is it? It happens to every one of them up there.", mood = "Calm", act = "Nod" }, { say = "Let's leave them to it for a minute, shall we?", mood = "Wink", act = "Nod" } },
} :: { [string]: { Line } }
-- Three on the trot; and a couple gone wrong, with what would help: they had one and lost it, or never got near.
Book.WON_ROW = {
	{ say = "Three in a row? They'll all be after you now, you know.", mood = "Wink", act = "Cheer" },
	{ say = "You're on a roll! The bots have started whispering about you.", mood = "Happy", act = "Cheer" },
} :: { Line }
Book.LOST_HELD = {
	{ say = "You had it, too. Save your Boost for when somebody's right behind you.", mood = "Calm", act = "Nod" },
	{ say = "They keep getting it off you? Shove them just before they swing.", mood = "Calm", act = "Think" },
	{ say = "Holding on's the hard part. Somewhere high up, they've further to come.", mood = "Curious", act = "Think" },
} :: { Line }
Book.LOST_NONE = {
	{ say = "Try the cocoon nobody's running for. That's one fight fewer.", mood = "Curious", act = "Think" },
	{ say = "Go for somebody who's just been hit. They can hardly hold on as it is.", mood = "Wink", act = "Nod" },
} :: { Line }
Book.WON_MANY = { say = "More than one! Leave some for the rest of us!", mood = "Happy", act = "Cheer" } :: Line
Book.LOST = {
	{ say = "Tough round. Shake it off, you'll get the next one!", mood = "Happy", act = "Nod" },
	{ say = "They got away with it this time. This time!", mood = "Wink", act = "Nod" },
} :: { Line }
Book.RARE = {
	{ say = "WOW. {pet}! Do you know how rare that is?!", mood = "Happy", act = "Cheer" },
	{ say = "{pet}! I've only ever seen drawings of one!", mood = "Curious", act = "Cheer" },
} :: { Line }

-- Things worth stopping for. (`have` reaches `need` once, ever.)
Book.PROUD = {
	{ id = "won10", need = 10, have = function(s)
		return s.won
	end, line = { say = "Ten cocoons won! I remember when you couldn't hold one.", mood = "Happy", act = "Cheer" } },
	{ id = "won50", need = 50, have = function(s)
		return s.won
	end, line = { say = "Fifty cocoons! People are starting to talk about you.", mood = "Happy", act = "Cheer" } },
	{ id = "won200", need = 200, have = function(s)
		return s.won
	end, line = { say = "Two hundred. I've run out of things to teach you.", mood = "Wink", act = "Cheer" } },
	{ id = "pets10", need = 10, have = function(s)
		return #s.pets
	end, line = { say = "Ten pets! It's getting loud in here. I love it.", mood = "Happy", act = "Cheer" } },
	{ id = "level5", need = 10, have = function(s)
		return math.max(s.levels.speed, s.levels.strength, s.levels.power, s.levels.grip)
	end, line = { say = "Level ten! Every tenth level comes with a cocoon. Did you see?", mood = "Happy", act = "Cheer" } },
	{ id = "level50", need = 50, have = function(s)
		return math.max(s.levels.speed, s.levels.strength, s.levels.power, s.levels.grip)
	end, line = { say = "Level fifty! I had to look twice. That's halfway to the very top.", mood = "Happy", act = "Cheer" } },
	{ id = "level10", need = Config.TopLevel, have = function(s)
		return math.max(s.levels.speed, s.levels.strength, s.levels.power, s.levels.grip)
	end, line = { say = "Level one hundred! There's nothing left that machine can teach you.", mood = "Happy", act = "Cheer" } },
	{ id = "star1", need = 1, have = function(s)
		return s.stars or 0
	end, line = { say = "You evolved! I've only seen a handful of people do that. Look at you shine!", mood = "Happy", act = "Cheer" } },
} :: { { id: string, need: number, have: (save: any) -> number, line: Line } }

---------------------------------------------------------------------------------------------------
-- Tips
---------------------------------------------------------------------------------------------------
local function lowest(s: any): number
	return math.min(s.levels.speed, s.levels.strength, s.levels.power, s.levels.grip)
end
-- The ones that fit the moment come first; the rest are true any time.
Book.TIPS = {
	{ id = "collect", when = function(_, c)
		return c.pad >= 100
	end, line = { say = "Your pets have earned {pad}. It's waiting on the pad!", mood = "Happy", act = "Point" } },
	{ id = "room", when = function(s)
		return #s.pets > s.spaces and (Economy.spacePrice(s.spaces) or math.huge) <= s.money
	end, line = { say = "Only pets on show earn money. You could buy room for one more!", mood = "Curious", act = "Think" } },
	-- (Only with some of them resting: fusing three that earn would earn less.)
	{ id = "fuse", when = function(s)
		if #s.pets <= s.spaces then
			return false
		end
		for _, p in s.pets do
			if Economy.finer(p.finish) and #Economy.twins(s.pets, p) >= Config.Fuse - 1 then
				return true
			end
		end
		return false
	end, line = { say = "You've got three pets the same! Fuse them in the Pets menu for a finer one.", mood = "Happy", act = "Point" } },
	{ id = "trade", when = Economy.spares, line = { say = "Five spare pets of a kind? Trade them up for a better cocoon! It's in the Pets menu.", mood = "Happy", act = "Point" } },
	{ id = "star", when = function(s)
		local all, most = Economy.trained(s.levels, s.stars or 0)
		return all >= most and Economy.starPrice(s.stars or 0) ~= nil
	end, line = { say = "You've trained enough to evolve! It's under Goals.", mood = "Curious", act = "Think" } },
	{ id = "cheap", when = function(s)
		return (Economy.trainPrice(lowest(s)) or math.huge) <= s.money
	end, line = { say = "You can afford some training. The low levels are the best value.", mood = "Wink", act = "Think" } },
	{ id = "second", when = function(s)
		local n = 0
		for _ in s.abilities do
			n += 1
		end
		return n == 1
	end, line = { say = "You've got room for more abilities. You can carry four at once!", mood = "Curious", act = "Think" } },
	{ id = "grip", when = function(s)
		return s.levels.grip == 0 and s.rides >= 3
	end, line = { say = "Do cocoons keep getting knocked loose? Try the grip trainer.", mood = "Curious", act = "Think" } },
	{ id = "shut", when = function(_, c)
		return not c.open
	end, line = { say = "Vespera's asleep. Her gate opens at {opens}, in {in}.", mood = "Calm", act = "Think" } },
	{ id = "openNow", when = function(_, c)
		return c.open and not c.beaten
	end, line = { say = "Vespera's gate is still open today. She shuts it in {left}.", mood = "Worried", act = "Urgent" } },
	{ id = "shove", line = { say = "Holding a cocoon? Your weapon button shoves everyone near you away.", mood = "Wink", act = "Point" } },
	{ id = "breathe", line = { say = "Stay out of reach for three seconds and your grip comes back.", mood = "Calm", act = "Think" } },
	{ id = "tighter", line = { say = "The longer you hold a cocoon, the tighter your grip gets.", mood = "Happy", act = "Nod" } },
	{ id = "boost", line = { say = "Save your Boost for right after you grab. It's back in 12 seconds.", mood = "Wink", act = "Nod" } },
	{ id = "late", line = { say = "The last ten seconds are the wildest. Keep an ability ready for them.", mood = "Curious", act = "Think" } },
	{ id = "friends", line = { say = "Bring a friend. Your pets earn 20% more while they're here!", mood = "Happy", act = "Cheer" } },
	{ id = "goals", line = { say = "There are three new goals every day. Do all three and you get a cocoon!", mood = "Happy", act = "Point" } },
	{ id = "twist", line = { say = "Check the twist beside the clock. It changes what's worth doing!", mood = "Curious", act = "Think" } },
	{ id = "away", line = { say = "Your pets keep earning a little while you're gone, for up to 8 hours.", mood = "Happy", act = "Nod" } },
	{ id = "season", line = { say = "Every season has its own cocoon, and its own pet. Then it's gone until next year.", mood = "Curious", act = "Think" } },
	{ id = "portal", line = { say = "There's a portal up in the arena. It only works once a round, so be quick!", mood = "Wink", act = "Point" } },
} :: { Tip }

---------------------------------------------------------------------------------------------------
-- What the server remembers a player has heard: these names and no others.
---------------------------------------------------------------------------------------------------
Book.NOTES = { woke = true, beaten = true, tour = true, snatched = true, buttons = true, buttons2 = true } :: { [string]: boolean }
for name in Book.LESSONS do
	Book.NOTES[name] = true
end
-- (And what they've tried, of the things only their own screen sees.)
for _, name in Ideas.NOTES do
	Book.NOTES[name] = true
end
for _, c in Book.STORY do
	Book.NOTES[c.id] = true
	Book.NOTES["call_" .. c.id] = true
end
for _, p in Book.PROUD do
	Book.NOTES[p.id] = true
end

-- The story as far as this player has it: what they've heard, then the next part of it, open or not.
function Book.chapters(save: any): { { chapter: Chapter, heard: boolean, open: boolean } }
	local out = {}
	for _, c in Book.STORY do
		local heard = save.orin[c.id] == true
		local open = heard or c.have(save) >= c.need
		table.insert(out, { chapter = c, heard = heard, open = open })
		if not heard then
			break
		end
	end
	return out
end

return Book
