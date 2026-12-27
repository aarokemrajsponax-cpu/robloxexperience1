--!strict
-- Every sound in the game, by what it's for. All of them are from Roblox's own licensed library
-- (Pro Sound Effects, APM and Roblox), so nothing needs uploading. Each was measured: `from` is where it
-- really starts (many begin with a moment of silence), and `volume` brings it to the level its job
-- needs, so a quiet recording and a loud one land the same. A name with several takes turns.
-- `with`: more recordings played on top at the same moment. A good hit is several sounds at once: the crack
-- of the thing itself, a punch under it, and for the big ones a boom under that.
-- `climb`: again within this many seconds and it's a note higher each time: a run of hits, a shower of coins.
-- `duck`: how far the music steps back for it (0 not at all, 1 to silence). `jingle`: a little tune;
-- only one of those plays at a time. `fade`: it's cut out of something longer, and dies away over this many
-- seconds. `instead`: what's heard if Roblox won't hand this one over.
-- Anything won, hatched or achieved is trumpets: a short call for the small ones, the Regal Fanfare for the big.

export type Take = { id: number, from: number, to: number, volume: number, pitch: number?, fade: number? }
export type Sound = { pitch: number, spread: number, takes: { Take }, with: { Take }?, climb: number?, duck: number?, jingle: boolean?, instead: string? }

local SoundBook: { [string]: Sound } = {
	swing_Bat = { pitch = 1.1, spread = 0.08, takes = { { id = 9113305619, from = 0.10, to = 0.57, volume = 0.38 }, { id = 9113305311, from = 0.01, to = 0.47, volume = 0.77 }, { id = 9113305333, from = 0.01, to = 0.47, volume = 0.77 } } },
	hit_Bat = { climb = 1.6, pitch = 1, spread = 0.05, takes = { { id = 9125380872, from = 0.43, to = 0.98, volume = 1.11 }, { id = 9113321150, from = 0.00, to = 0.45, volume = 1.33 }, { id = 9113321143, from = 0.00, to = 0.60, volume = 2.43 } }, with = { { id = 9117969878, from = 0.00, to = 0.32, volume = 0.49 } } },
	body = { pitch = 1, spread = 0.08, takes = { { id = 9113487470, from = 0.00, to = 0.48, volume = 0.81 } } },
	swing_Slap = { pitch = 0.95, spread = 0.06, takes = { { id = 9120718279, from = 0.40, to = 1.40, volume = 0.28 }, { id = 9126046512, from = 0.03, to = 0.59, volume = 1.06 } } },
	hit_Slap = { climb = 1.6, pitch = 0.95, spread = 0.05, takes = { { id = 9114772106, from = 0.00, to = 0.45, volume = 1.00 }, { id = 9114771792, from = 0.00, to = 0.45, volume = 1.02 }, { id = 9120648102, from = 0.00, to = 0.45, volume = 1.52 } }, with = { { id = 9117969584, from = 0.00, to = 0.30, volume = 0.41 } } },
	swing_Squeaker = { pitch = 1.25, spread = 0.1, takes = { { id = 9126283906, from = 0.08, to = 0.76, volume = 1.83 } } },
	hit_Squeaker = { climb = 1.6, pitch = 1.05, spread = 0.08, takes = { { id = 9125994313, from = 0.00, to = 0.45, volume = 1.38 }, { id = 9125994570, from = 0.00, to = 0.68, volume = 0.84 }, { id = 9125994543, from = 0.00, to = 0.45, volume = 2.01 }, { id = 9125994558, from = 0.00, to = 0.45, volume = 4.12 } }, with = { { id = 9113854388, from = 0.00, to = 0.30, volume = 1.58 }, { id = 9117969584, from = 0.00, to = 0.30, volume = 0.26 } } },
	swing_Glove = { pitch = 1, spread = 0.05, takes = { { id = 16480566008, from = 0.00, to = 0.58, volume = 0.45 } } },
	hit_Glove = { climb = 1.6, pitch = 1, spread = 0.05, takes = { { id = 9117969990, from = 0.00, to = 0.38, volume = 0.52 }, { id = 9117970193, from = 0.00, to = 0.42, volume = 0.45 }, { id = 9117970227, from = 0.00, to = 0.40, volume = 0.54 } }, with = { { id = 9113575800, from = 0.00, to = 0.51, volume = 1.35 } } },
	swing_Pan = { pitch = 0.9, spread = 0.06, takes = { { id = 9126284289, from = 0.18, to = 0.71, volume = 1.27 } } },
	hit_Pan = { climb = 1.6, pitch = 1, spread = 0.04, takes = { { id = 9125782644, from = 0.00, to = 0.50, volume = 0.87 }, { id = 9125781216, from = 0.00, to = 0.71, volume = 0.88 }, { id = 9125782020, from = 0.00, to = 0.62, volume = 1.15 } }, with = { { id = 9117969717, from = 0.01, to = 0.36, volume = 0.38 } } },
	swing_Moon = { pitch = 1.1, spread = 0.07, takes = { { id = 9119749044, from = 0.28, to = 0.56, volume = 0.32 }, { id = 9120742716, from = 0.04, to = 0.38, volume = 0.29 } } },
	hit_Moon = { climb = 1.6, pitch = 1.1, spread = 0.04, takes = { { id = 9119746751, from = 0.00, to = 0.51, volume = 0.48 }, { id = 9119746759, from = 0.00, to = 0.23, volume = 0.69 }, { id = 9119072660, from = 0.00, to = 0.29, volume = 0.51 } }, with = { { id = 9117969584, from = 0.00, to = 0.30, volume = 0.46 }, { id = 9116421639, from = 0.01, to = 0.60, volume = 0.52 } } },
	swing_Storm = { pitch = 0.85, spread = 0.05, takes = { { id = 9126229280, from = 0.11, to = 0.50, volume = 0.44 }, { id = 9120742710, from = 0.02, to = 0.30, volume = 0.91 } } },
	hit_Storm = { climb = 1.6, pitch = 1, spread = 0.05, takes = { { id = 9116274415, from = 0.50, to = 1.50, volume = 1.36 }, { id = 9116277062, from = 0.45, to = 1.45, volume = 0.64 }, { id = 9116275998, from = 0.70, to = 1.15, volume = 0.71 } }, with = { { id = 9117970193, from = 0.00, to = 0.42, volume = 0.40 }, { id = 9043341682, from = 0.00, to = 1.14, volume = 0.35 } } },
	hurt = { pitch = 1, spread = 0.05, takes = { { id = 9113487341, from = 0.00, to = 0.61, volume = 1.46 } }, with = { { id = 9117969687, from = 0.01, to = 0.36, volume = 0.47 } } },
	out = { duck = 0.25, pitch = 1, spread = 0.03, takes = { { id = 9125640290, from = 0.02, to = 0.87, volume = 1.70 } }, with = { { id = 9117970193, from = 0.00, to = 0.42, volume = 0.51 }, { id = 9043341682, from = 0.00, to = 1.14, volume = 0.44 } } },
	outSlide = { pitch = 1, spread = 0.03, takes = { { id = 9119197913, from = 0.00, to = 1.50, volume = 5.00 } } },
	back = { pitch = 1.1, spread = 0, takes = { { id = 15675055424, from = 0.00, to = 0.48, volume = 0.43 } } },
	grab = { pitch = 1, spread = 0.03, takes = { { id = 17208319162, from = 0.00, to = 0.83, volume = 1.60 } }, with = { { id = 9116422213, from = 0.00, to = 0.80, volume = 0.53 } } },
	loose = { pitch = 1, spread = 0.04, takes = { { id = 9117841338, from = 0.00, to = 0.47, volume = 1.31 } } },
	shove = { pitch = 1, spread = 0.04, takes = { { id = 9120749311, from = 0.67, to = 2.17, volume = 0.41 } }, with = { { id = 9120769331, from = 0.20, to = 1.30, volume = 0.37 } } },
	settle = { pitch = 1.1, spread = 0, takes = { { id = 9116785204, from = 0.09, to = 0.64, volume = 3.97 } } },
	boost = { pitch = 1, spread = 0.03, takes = { { id = 9126229255, from = 0.09, to = 0.82, volume = 0.55 } }, with = { { id = 9120716440, from = 0.13, to = 1.10, volume = 0.39 } } },
	pad = { pitch = 1, spread = 0.04, takes = { { id = 16480568993, from = 0.00, to = 0.50, volume = 0.45 } } },
	portal = { pitch = 1, spread = 0, takes = { { id = 9116422213, from = 0.00, to = 0.93, volume = 1.31 } } },
	station = { pitch = 1, spread = 0, takes = { { id = 9117297453, from = 0.30, to = 2.60, volume = 1.19 } } },
	tick = { pitch = 1, spread = 0, takes = { { id = 16480578434, from = 0.01, to = 0.80, volume = 0.36 } } },
	go = { pitch = 1, spread = 0, takes = { { id = 16480574637, from = 0.00, to = 1.35, volume = 0.38 } }, with = { { id = 9043341682, from = 0.00, to = 1.14, volume = 0.55 } } },
	timeUp = { duck = 0.35, pitch = 0.8, spread = 0, takes = { { id = 16480574637, from = 0.00, to = 0.70, volume = 0.54 } }, with = { { id = 9043341682, from = 0.00, to = 1.14, volume = 0.49 } } },
	win = { duck = 0.8, jingle = true, pitch = 1, spread = 0, takes = { { id = 1846266840, from = 0.55, to = 4.40, volume = 0.55 }, { id = 1846266894, from = 0.33, to = 4.90, volume = 0.56 } }, with = { { id = 9120975406, from = 0.25, to = 3.90, volume = 0.37 } } },
	lose = { duck = 0.5, pitch = 1, spread = 0, takes = { { id = 1844306650, from = 1.06, to = 2.90, volume = 0.63 } } },
	repel = { pitch = 1, spread = 0, takes = { { id = 9116384485, from = 0.10, to = 1.20, volume = 0.39 } } },
	shield = { pitch = 1, spread = 0, takes = { { id = 9116393976, from = 0.02, to = 1.30, volume = 0.92 } } },
	shieldEnd = { pitch = 1, spread = 0, takes = { { id = 9117841602, from = 0.00, to = 0.47, volume = 1.00 } } },
	grip = { pitch = 1, spread = 0, takes = { { id = 9116785204, from = 0.09, to = 0.64, volume = 4.72 } } },
	dash = { pitch = 1.05, spread = 0.04, takes = { { id = 9125647922, from = 0.09, to = 1.36, volume = 0.95 } } },
	decoy = { pitch = 1, spread = 0, takes = { { id = 9125639499, from = 0.02, to = 0.77, volume = 2.47 } } },
	helper = { pitch = 1, spread = 0, takes = { { id = 9118484986, from = 0.04, to = 1.35, volume = 3.87 } } },
	guard = { pitch = 1, spread = 0.04, takes = { { id = 9113157634, from = 0.61, to = 1.24, volume = 0.42 }, { id = 9113157481, from = 0.24, to = 0.85, volume = 0.60 }, { id = 9113157625, from = 0.25, to = 0.95, volume = 0.76 } } },
	freeze = { pitch = 1.1, spread = 0.03, takes = { { id = 9125611419, from = 0.31, to = 1.81, volume = 0.50 }, { id = 9125611312, from = 0.46, to = 1.96, volume = 0.49 } } },
	thaw = { pitch = 1.1, spread = 0.06, takes = { { id = 9114863539, from = 0.09, to = 0.99, volume = 1.37 } } },
	glitch = { pitch = 1, spread = 0.04, takes = { { id = 9125998684, from = 0.12, to = 1.02, volume = 1.91 } } },
	heal = { pitch = 1, spread = 0, takes = { { id = 9116395179, from = 0.00, to = 2.30, volume = 5.00 } } },
	magnet = { pitch = 1, spread = 0, takes = { { id = 9118159097, from = 0.15, to = 1.84, volume = 1.00 } } },
	crack = { pitch = 1, spread = 0.06, takes = { { id = 9113959343, from = 0.16, to = 0.99, volume = 2.04 }, { id = 9113959071, from = 0.16, to = 0.93, volume = 4.27 }, { id = 9113958797, from = 0.16, to = 0.82, volume = 2.72 }, { id = 9120490790, from = 0.16, to = 0.65, volume = 4.16 } }, with = { { id = 9117969584, from = 0.00, to = 0.30, volume = 0.32 } } },
	reveal = { duck = 0.4, pitch = 1, spread = 0, takes = { { id = 9116384485, from = 0.10, to = 1.10, volume = 0.40 } }, with = { { id = 9116426026, from = 0.19, to = 2.50, volume = 0.84 } } },
	revealBig = { duck = 0.6, pitch = 1, spread = 0, takes = { { id = 9116384473, from = 0.23, to = 1.30, volume = 0.50 } }, with = { { id = 9043341682, from = 0.00, to = 1.14, volume = 0.39 }, { id = 9116425770, from = 0.18, to = 2.80, volume = 0.84 } } },
	fanfare = { duck = 0.8, jingle = true, pitch = 1, spread = 0, takes = { { id = 1845463480, from = 0.10, to = 6.40, volume = 0.49, fade = 0.6 } } },
	hatch = { duck = 0.5, jingle = true, pitch = 1, spread = 0, takes = { { id = 1846266882, from = 0.55, to = 3.60, volume = 0.46 } } }, -- (an ordinary pet)
	steal = { duck = 0.35, pitch = 1, spread = 0, instead = "stealBell", takes = { { id = 85475858993795, from = 0.00, to = 1.60, volume = 0.60, fade = 0.4 } } }, -- (a cocoon out of somebody else's hands)
	stealBell = { duck = 0.35, pitch = 1.06, spread = 0, takes = { { id = 9045127805, from = 0.00, to = 1.90, volume = 0.80 } }, with = { { id = 9120742716, from = 0.04, to = 0.38, volume = 0.36 } } },
	coins = { climb = 0.9, pitch = 1, spread = 0.03, takes = { { id = 127645268874265, from = 0.02, to = 0.65, volume = 1.04 }, { id = 9113850111, from = 0.00, to = 0.60, volume = 0.47 } } },
	register = { pitch = 1, spread = 0, takes = { { id = 10066947742, from = 0.00, to = 0.66, volume = 2.29 } }, with = { { id = 9113850111, from = 0.00, to = 0.60, volume = 0.42 } } },
	click = { pitch = 1, spread = 0.03, takes = { { id = 15675032796, from = 0.00, to = 0.45, volume = 2.11 } } },
	press = { pitch = 1, spread = 0.03, takes = { { id = 15675059323, from = 0.00, to = 0.45, volume = 0.56 } } },
	hover = { pitch = 1, spread = 0.04, takes = { { id = 10066931761, from = 0.00, to = 0.45, volume = 1.07 } } },
	open = { pitch = 1, spread = 0, takes = { { id = 15675024286, from = 0.09, to = 0.93, volume = 0.35 } } },
	close = { pitch = 1, spread = 0, takes = { { id = 15675028888, from = 0.06, to = 0.75, volume = 0.36 } } },
	pop = { pitch = 1, spread = 0.06, takes = { { id = 15675055424, from = 0.00, to = 0.48, volume = 0.36 } } },
	orin = { pitch = 1.5, spread = 0.14, takes = { { id = 15675055424, from = 0.00, to = 0.16, volume = 0.12 } } }, -- (his voice: one small note)
	notice = { pitch = 1, spread = 0, takes = { { id = 15675043410, from = 0.00, to = 0.75, volume = 0.42 } } },
	nope = { pitch = 1, spread = 0, takes = { { id = 17208372272, from = 0.00, to = 1.26, volume = 0.34 } } },
	upgrade = { duck = 0.35, pitch = 1, spread = 0, takes = { { id = 1839901334, from = 0.04, to = 2.80, volume = 0.40 } }, with = { { id = 9116421639, from = 0.01, to = 0.60, volume = 0.58 } } },
	ding = { pitch = 1, spread = 0, takes = { { id = 9119642644, from = 0.01, to = 2.81, volume = 5.00 } } },
	doors = { pitch = 1, spread = 0, takes = { { id = 9114305290, from = 0.57, to = 2.83, volume = 1.14 } } },
	winBig = { duck = 0.85, jingle = true, pitch = 1, spread = 0, takes = { { id = 1845463480, from = 0.10, to = 9.85, volume = 0.52, fade = 0.5 } }, with = { { id = 9120975204, from = 0.40, to = 6.40, volume = 0.46 } } },
	rise = { pitch = 1, spread = 0, takes = { { id = 9125626856, from = 1.07, to = 3.07, volume = 0.45 } } },
	riseLong = { duck = 0.5, pitch = 1, spread = 0, takes = { { id = 9125626784, from = 1.72, to = 4.95, volume = 0.47 } } },
	-- Vespera, her gate and her Domain.
	gateOpen = { pitch = 1, spread = 0, takes = { { id = 9125544480, from = 1.64, to = 6.46, volume = 2.00 } } },
	gateShut = { pitch = 0.8, spread = 0, takes = { { id = 9116892199, from = 0.32, to = 3.32, volume = 0.73 } } },
	herEnter = { duck = 0.5, pitch = 0.9, spread = 0, takes = { { id = 9114630316, from = 0.00, to = 5.00, volume = 1.17 } } },
	herSlash = { pitch = 1, spread = 0.05, takes = { { id = 9125647212, from = 1.03, to = 2.40, volume = 4.38 }, { id = 9125646917, from = 1.11, to = 2.29, volume = 2.92 }, { id = 9125646724, from = 1.10, to = 2.70, volume = 3.89 } } },
	herPetals = { pitch = 1, spread = 0.04, takes = { { id = 9116418035, from = 0.74, to = 2.67, volume = 1.53 } } },
	herGust = { pitch = 0.9, spread = 0.04, takes = { { id = 9113077334, from = 0.72, to = 2.67, volume = 1.49 } } },
	herRing = { pitch = 0.9, spread = 0.03, takes = { { id = 9125404320, from = 0.03, to = 2.15, volume = 0.61 }, { id = 9125403433, from = 0.04, to = 2.27, volume = 0.65 } } },
	herBrood = { pitch = 1.1, spread = 0.05, takes = { { id = 9113993159, from = 0.93, to = 2.60, volume = 5.00 }, { id = 9113993281, from = 1.33, to = 2.85, volume = 5.00 } } },
	herBeams = { pitch = 0.9, spread = 0, takes = { { id = 9114314399, from = 0.75, to = 3.20, volume = 0.31 } } },
	herMark = { pitch = 1, spread = 0, takes = { { id = 9113802079, from = 0.30, to = 4.30, volume = 2.50 } } },
	herThorns = { pitch = 0.95, spread = 0.03, takes = { { id = 9114221264, from = 0.20, to = 2.36, volume = 1.22 }, { id = 9114221443, from = 0.22, to = 2.61, volume = 1.06 } } },
	herDive = { pitch = 1, spread = 0.03, takes = { { id = 9120780712, from = 0.09, to = 2.59, volume = 1.27 }, { id = 9120781361, from = 0.04, to = 2.54, volume = 1.14 } } },
	herStorm = { pitch = 1, spread = 0.05, takes = { { id = 9116274415, from = 0.10, to = 1.70, volume = 0.98 }, { id = 9116277062, from = 0.03, to = 1.63, volume = 0.49 } } },
	herGuard = { pitch = 1.1, spread = 0, takes = { { id = 9113802228, from = 0.16, to = 4.16, volume = 3.55 } } },
	herRage = { pitch = 0.75, spread = 0, takes = { { id = 9125544480, from = 1.64, to = 6.46, volume = 2.00 } } },
	herTurn = { duck = 0.5, pitch = 1, spread = 0, takes = { { id = 9120286427, from = 0.14, to = 3.45, volume = 1.50 } }, with = { { id = 9043341682, from = 0.00, to = 1.14, volume = 0.55, pitch = 0.8 } } },
	herFall = { duck = 0.7, pitch = 1, spread = 0, takes = { { id = 9125604611, from = 0.00, to = 8.00, volume = 1.23 } } },
	landSlash = { pitch = 1, spread = 0.06, takes = { { id = 9119746751, from = 0.00, to = 0.51, volume = 0.52 }, { id = 9119746759, from = 0.00, to = 0.23, volume = 0.48 } } },
	landPetal = { pitch = 1.2, spread = 0.1, takes = { { id = 9114464690, from = 0.01, to = 0.71, volume = 0.72 }, { id = 9114465041, from = 0.01, to = 0.51, volume = 0.47 } } },
	landBoom = { pitch = 1, spread = 0.05, takes = { { id = 9126009582, from = 0.00, to = 1.37, volume = 2.11 }, { id = 9126009541, from = 0.00, to = 1.46, volume = 1.46 }, { id = 9126009589, from = 0.00, to = 1.63, volume = 2.04 } }, with = { { id = 9043341682, from = 0.00, to = 1.14, volume = 0.49 } } },
	landLight = { pitch = 1.1, spread = 0.08, takes = { { id = 9116233551, from = 0.42, to = 1.57, volume = 0.47 }, { id = 9116235979, from = 0.38, to = 1.05, volume = 0.61 } } },
	crumble = { pitch = 0.9, spread = 0.03, takes = { { id = 9114221862, from = 0.08, to = 2.68, volume = 1.51 } } },
	bloomWake = { pitch = 1, spread = 0.03, takes = { { id = 9116420641, from = 1.25, to = 3.57, volume = 1.12 } } },
	bloomLit = { pitch = 1.25, spread = 0.02, takes = { { id = 9125641284, from = 0.32, to = 2.28, volume = 2.64 } } },
	guardOff = { pitch = 1, spread = 0, takes = { { id = 9114592245, from = 0.41, to = 0.96, volume = 1.93 } } },
	beat = { pitch = 0.8, spread = 0, takes = { { id = 9119855716, from = 0.30, to = 1.50, volume = 0.68 } } },
	swarm = { pitch = 1.4, spread = 0.05, takes = { { id = 9113992822, from = 1.10, to = 2.59, volume = 5.00 } } },
}

return SoundBook
