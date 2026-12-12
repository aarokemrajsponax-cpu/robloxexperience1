--!nocheck
-- (Build 137) The twenty guests of tests/playtest75.luau (their first visit) and tests/retention.luau
-- (the thirty days after it), in one place so the two never drift apart. Who they are is an
-- estimate, written down so it can be argued with.
--
-- source: where they came from; boredom: how fast attention drains (1 normal); greed: how much
-- money moves them; novelty: how much new things do; spend: their wish to spend Robux (0 to 1);
-- budget: Robux they have; likes: how much each game appeals (0 to 1, missing = 0.4); plan: how
-- they choose ("fun": what feels best now, "follow": the goal card, then fun, "fixed", "switch",
-- "afk"); tour: takes the Concierge's tour; back: a returning guest's earlier progress.

return {
	{ name = "Jay", age = 8, who = "TikTok ad, wants action now", source = "tiktok", device = "phone", skill = 0.3, pace = 1.4, boredom = 1.5, greed = 0.9, novelty = 1.2, spend = 0.35, budget = 400, plan = "follow", likes = { luxe = 0.9, basement = 0.7, race = 0.8 } },
	{ name = "Lily", age = 10, who = "TikTok ad, loves pets and collecting", source = "tiktok", device = "tablet", skill = 0.35, pace = 1.3, boredom = 1.3, greed = 0.7, novelty = 1.1, spend = 0.45, budget = 800, plan = "follow", likes = { luxe = 0.7, gala = 0.8 }, collects = true },
	{ name = "Max", age = 12, who = "Reddit post, competitive", source = "reddit", device = "desktop", skill = 0.8, pace = 0.9, boredom = 1.1, greed = 1.0, novelty = 0.9, spend = 0.25, budget = 1000, plan = "fun", likes = { basement = 0.9, race = 0.9, executive = 0.8 } },
	{ name = "Ava", age = 14, who = "TikTok ad, skeptical, switches fast", source = "tiktok", device = "phone", skill = 0.5, pace = 1.15, boredom = 1.7, greed = 0.8, novelty = 1.3, spend = 0.15, budget = 200, plan = "switch" },
	{ name = "Noah", age = 9, who = "friend's invite, plays with them", source = "friend", device = "phone", skill = 0.35, pace = 1.35, boredom = 1.0, greed = 0.7, novelty = 1.0, spend = 0.3, budget = 400, plan = "fun", likes = { gala = 0.9, race = 0.9, luxe = 0.6 } },
	{ name = "Zoe", age = 16, who = "YouTube video, wants to get rich", source = "youtube", device = "desktop", skill = 0.7, pace = 1.0, boredom = 1.0, greed = 1.3, novelty = 0.8, spend = 0.3, budget = 1700, plan = "fun", likes = { luxe = 0.9, executive = 0.9, basement = 0.6 } },
	{ name = "Ben", age = 11, who = "Reddit ad, gets bored easily", source = "reddit", device = "desktop", skill = 0.55, pace = 1.0, boredom = 1.8, greed = 0.9, novelty = 1.2, spend = 0.2, budget = 400, plan = "fun", likes = { race = 0.8, basement = 0.7 } },
	{ name = "Mia", age = 13, who = "TikTok ad, fashion and status", source = "tiktok", device = "phone", skill = 0.45, pace = 1.2, boredom = 1.2, greed = 0.8, novelty = 1.0, spend = 0.5, budget = 1000, plan = "follow", likes = { gala = 0.9, luxe = 0.6 }, shopper = true },
	{ name = "Leo", age = 7, who = "younger sibling, taps everything", source = "friend", device = "tablet", skill = 0.15, pace = 1.6, boredom = 1.4, greed = 0.6, novelty = 1.4, spend = 0.2, budget = 80, plan = "switch" },
	{ name = "Ivy", age = 15, who = "searching 'brainrot tycoon'", source = "search", device = "desktop", skill = 0.6, pace = 1.0, boredom = 1.0, greed = 1.1, novelty = 0.9, spend = 0.35, budget = 800, plan = "fun", likes = { luxe = 0.8, basement = 0.6 }, collects = true },
	{ name = "Dan", age = 24, who = "adult, wants a good game, plays tables", source = "search", device = "desktop", skill = 0.75, pace = 0.95, boredom = 0.9, greed = 0.8, novelty = 0.9, spend = 0.4, budget = 2000, plan = "fun", likes = { tables = 0.9, executive = 0.8, basement = 0.6 }, tour = true },
	{ name = "Kim", age = 31, who = "adult, casual on a phone at lunch", source = "reddit", device = "phone", skill = 0.5, pace = 1.2, boredom = 1.1, greed = 0.9, novelty = 0.8, spend = 0.35, budget = 1000, plan = "fun", likes = { tables = 0.7, luxe = 0.6, gala = 0.6 }, minutes = 30 },
	{ name = "Raj", age = 19, who = "min-maxer, grinds the best rate", source = "youtube", device = "desktop", skill = 0.9, pace = 0.85, boredom = 0.8, greed = 1.4, novelty = 0.6, spend = 0.3, budget = 2000, plan = "fun", likes = { executive = 1.0, basement = 0.8, luxe = 0.8 } },
	{ name = "Sky", age = 12, who = "AFK farmer: parks and lets the squad earn", source = "friend", device = "desktop", skill = 0.3, pace = 1.0, boredom = 0.5, greed = 1.0, novelty = 0.5, spend = 0.2, budget = 400, plan = "afk" },
	{ name = "Ana", age = 10, who = "TikTok ad, unlucky, falls a lot", source = "tiktok", device = "phone", skill = 0.1, pace = 1.4, boredom = 1.3, greed = 0.8, novelty = 1.1, spend = 0.3, budget = 400, plan = "follow", likes = { basement = 0.6, luxe = 0.6, gala = 0.7 } },
	{ name = "Tom", age = 13, who = "returning regular, day 4", source = "returning", device = "desktop", skill = 0.7, pace = 1.0, boredom = 1.0, greed = 1.1, novelty = 0.8, spend = 0.35, budget = 1000, plan = "fun", likes = { luxe = 0.8, executive = 0.9, race = 0.6 }, back = { gilt = 1800000, rots = { "croissantino", "fromaggio", "teacupo" }, places = 1, asc = 0, giftsSeconds = 0 } },
	{ name = "Eve", age = 17, who = "returning whale-ish, day 12", source = "returning", device = "desktop", skill = 0.85, pace = 0.9, boredom = 0.9, greed = 1.2, novelty = 0.7, spend = 0.6, budget = 4500, plan = "fun", likes = { executive = 1.0, basement = 0.8, luxe = 0.8 }, back = { gilt = 30000000, rots = { "dragoDorato", "moonCheese", "teacupo", "croissantino", "fromaggio" }, places = 2, asc = 2 }, shopper = true },
	{ name = "Gia", age = 11, who = "friend's invite, social, party games", source = "friend", device = "phone", skill = 0.5, pace = 1.25, boredom = 1.1, greed = 0.6, novelty = 1.0, spend = 0.3, budget = 400, plan = "fun", likes = { gala = 1.0, race = 0.8 } },
	{ name = "Oli", age = 9, who = "YouTube ad, wants the heist", source = "youtube", device = "tablet", skill = 0.4, pace = 1.3, boredom = 1.2, greed = 0.9, novelty = 1.1, spend = 0.25, budget = 400, plan = "fun", likes = { executive = 1.0, luxe = 0.8 } },
	{ name = "Pat", age = 40, who = "parent playing with their kid, patient", source = "friend", device = "desktop", skill = 0.6, pace = 1.0, boredom = 0.7, greed = 0.6, novelty = 0.8, spend = 0.25, budget = 1000, plan = "fun", likes = { tables = 0.8, gala = 0.7, race = 0.7 }, tour = true },
}
