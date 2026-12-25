--!strict
-- Every sound in the game, by what it's for. All of them are from Roblox's own licensed library
-- (Pro Sound Effects and Roblox), so nothing needs uploading. Each was measured: `from` is where it
-- really starts (many begin with a moment of silence), and `volume` brings it to the level its job
-- needs, so a quiet recording and a loud one land the same. A name with several takes turns.

export type Take = { id: number, from: number, to: number, volume: number }
export type Sound = { pitch: number, spread: number, takes: { Take } }

local SoundBook: { [string]: Sound } = {
	swing_Bat = { pitch = 1.1, spread = 0.08, takes = { { id = 9113305619, from = 0.10, to = 0.57, volume = 0.21 }, { id = 9113305311, from = 0.01, to = 0.47, volume = 0.54 }, { id = 9113305333, from = 0.01, to = 0.47, volume = 0.54 } } },
	hit_Bat = { pitch = 1, spread = 0.07, takes = { { id = 9125380872, from = 0.43, to = 1.17, volume = 0.92 }, { id = 9113321150, from = 0.00, to = 0.45, volume = 1.99 }, { id = 9113321143, from = 0.00, to = 1.11, volume = 3.12 } } },
	body = { pitch = 1, spread = 0.08, takes = { { id = 9113487470, from = 0.00, to = 0.48, volume = 0.81 } } },
	swing_Slap = { pitch = 0.95, spread = 0.06, takes = { { id = 9120718279, from = 0.40, to = 1.40, volume = 0.28 }, { id = 9126046512, from = 0.03, to = 0.59, volume = 1.06 } } },
	hit_Slap = { pitch = 0.95, spread = 0.06, takes = { { id = 9114772106, from = 0.00, to = 0.45, volume = 1.27 }, { id = 9114771792, from = 0.00, to = 0.45, volume = 1.31 }, { id = 9120648102, from = 0.00, to = 0.45, volume = 1.47 } } },
	swing_Squeaker = { pitch = 1.25, spread = 0.1, takes = { { id = 9126283906, from = 0.08, to = 0.76, volume = 1.83 } } },
	hit_Squeaker = { pitch = 1.05, spread = 0.12, takes = { { id = 9125994313, from = 0.00, to = 0.45, volume = 0.96 }, { id = 9125994570, from = 0.00, to = 0.68, volume = 0.88 }, { id = 9125994543, from = 0.00, to = 0.45, volume = 2.06 }, { id = 9125994558, from = 0.00, to = 0.45, volume = 3.91 } } },
	swing_Glove = { pitch = 1, spread = 0.05, takes = { { id = 16480566008, from = 0.00, to = 0.58, volume = 0.45 } } },
	hit_Glove = { pitch = 1, spread = 0.08, takes = { { id = 9113575800, from = 0.00, to = 0.51, volume = 1.21 }, { id = 9113570289, from = 0.00, to = 0.47, volume = 1.15 }, { id = 9113576289, from = 0.00, to = 0.51, volume = 1.59 } } },
	swing_Pan = { pitch = 0.9, spread = 0.06, takes = { { id = 9126284289, from = 0.18, to = 0.71, volume = 1.27 } } },
	hit_Pan = { pitch = 1, spread = 0.05, takes = { { id = 9125782644, from = 0.00, to = 0.50, volume = 0.62 }, { id = 9125781216, from = 0.00, to = 0.71, volume = 0.73 }, { id = 9125782020, from = 0.00, to = 0.62, volume = 0.91 } } },
	hurt = { pitch = 1, spread = 0.06, takes = { { id = 9113487341, from = 0.00, to = 0.61, volume = 1.00 } } },
	out = { pitch = 1, spread = 0.04, takes = { { id = 9125640290, from = 0.02, to = 0.87, volume = 1.76 } } },
	outSlide = { pitch = 1, spread = 0.03, takes = { { id = 9119197913, from = 0.00, to = 1.50, volume = 5.00 } } },
	back = { pitch = 1.1, spread = 0, takes = { { id = 15675055424, from = 0.00, to = 0.48, volume = 0.43 } } },
	grab = { pitch = 1, spread = 0.03, takes = { { id = 17208319162, from = 0.00, to = 0.83, volume = 1.56 } } },
	loose = { pitch = 1, spread = 0.04, takes = { { id = 9117841338, from = 0.00, to = 0.47, volume = 1.31 } } },
	shove = { pitch = 1, spread = 0.05, takes = { { id = 9120749311, from = 0.67, to = 2.17, volume = 0.41 } } },
	settle = { pitch = 1.1, spread = 0, takes = { { id = 9116785204, from = 0.09, to = 0.64, volume = 3.97 } } },
	boost = { pitch = 1, spread = 0.03, takes = { { id = 9126229255, from = 0.09, to = 0.82, volume = 0.55 } } },
	pad = { pitch = 1, spread = 0.04, takes = { { id = 16480568993, from = 0.00, to = 0.50, volume = 0.45 } } },
	portal = { pitch = 1, spread = 0, takes = { { id = 9116422213, from = 0.00, to = 0.93, volume = 1.31 } } },
	station = { pitch = 1, spread = 0, takes = { { id = 9117297453, from = 0.30, to = 2.60, volume = 1.19 } } },
	tick = { pitch = 1, spread = 0, takes = { { id = 16480578434, from = 0.01, to = 0.80, volume = 0.36 } } },
	go = { pitch = 1, spread = 0, takes = { { id = 16480574637, from = 0.00, to = 1.35, volume = 0.54 } } },
	win = { pitch = 1, spread = 0, takes = { { id = 9125641284, from = 0.32, to = 2.58, volume = 3.30 } } },
	lose = { pitch = 1, spread = 0, takes = { { id = 9126267420, from = 0.00, to = 0.62, volume = 0.88 } } },
	repel = { pitch = 1, spread = 0, takes = { { id = 9116384485, from = 0.10, to = 1.20, volume = 0.39 } } },
	shield = { pitch = 1, spread = 0, takes = { { id = 9116393976, from = 0.02, to = 1.30, volume = 0.92 } } },
	shieldEnd = { pitch = 1, spread = 0, takes = { { id = 9117841602, from = 0.00, to = 0.47, volume = 1.00 } } },
	grip = { pitch = 1, spread = 0, takes = { { id = 9116785204, from = 0.09, to = 0.64, volume = 5.00 } } },
	dash = { pitch = 1.05, spread = 0.04, takes = { { id = 9125647922, from = 0.09, to = 1.36, volume = 0.95 } } },
	decoy = { pitch = 1, spread = 0, takes = { { id = 9125639499, from = 0.02, to = 0.77, volume = 2.47 } } },
	helper = { pitch = 1, spread = 0, takes = { { id = 9118484986, from = 0.04, to = 1.35, volume = 3.87 } } },
	heal = { pitch = 1, spread = 0, takes = { { id = 9116395179, from = 0.00, to = 2.30, volume = 5.00 } } },
	magnet = { pitch = 1, spread = 0, takes = { { id = 9118159097, from = 0.15, to = 1.84, volume = 1.00 } } },
	crack = { pitch = 1, spread = 0.08, takes = { { id = 9113959343, from = 0.16, to = 0.99, volume = 1.95 }, { id = 9113959071, from = 0.16, to = 0.93, volume = 3.93 }, { id = 9113958797, from = 0.16, to = 0.82, volume = 3.12 }, { id = 9120490790, from = 0.16, to = 0.65, volume = 3.20 } } },
	reveal = { pitch = 1, spread = 0, takes = { { id = 9116395085, from = 0.00, to = 3.80, volume = 5.00 } } },
	revealBig = { pitch = 1, spread = 0, takes = { { id = 9119447936, from = 0.44, to = 3.06, volume = 5.00 } } },
	fanfare = { pitch = 1, spread = 0, takes = { { id = 1845463480, from = 0.10, to = 6.40, volume = 0.49 } } },
	coins = { pitch = 1, spread = 0.06, takes = { { id = 127645268874265, from = 0.02, to = 0.65, volume = 0.83 }, { id = 9113704038, from = 0.19, to = 1.41, volume = 1.02 } } },
	register = { pitch = 1, spread = 0, takes = { { id = 9113728625, from = 0.00, to = 0.48, volume = 0.82 } } },
	click = { pitch = 1, spread = 0.03, takes = { { id = 15675032796, from = 0.00, to = 0.45, volume = 2.11 } } },
	press = { pitch = 1, spread = 0.03, takes = { { id = 15675059323, from = 0.00, to = 0.45, volume = 0.43 } } },
	hover = { pitch = 1, spread = 0.04, takes = { { id = 10066931761, from = 0.00, to = 0.45, volume = 1.07 } } },
	open = { pitch = 1, spread = 0, takes = { { id = 15675024286, from = 0.09, to = 0.93, volume = 0.35 } } },
	close = { pitch = 1, spread = 0, takes = { { id = 15675028888, from = 0.06, to = 0.75, volume = 0.36 } } },
	pop = { pitch = 1, spread = 0.06, takes = { { id = 15675055424, from = 0.00, to = 0.48, volume = 0.36 } } },
	notice = { pitch = 1, spread = 0, takes = { { id = 17208361335, from = 0.00, to = 0.80, volume = 0.36 } } },
	nope = { pitch = 1, spread = 0, takes = { { id = 17208372272, from = 0.00, to = 1.26, volume = 0.34 } } },
	upgrade = { pitch = 1, spread = 0, takes = { { id = 9119816241, from = 0.81, to = 2.98, volume = 1.59 } } },
	ding = { pitch = 1, spread = 0, takes = { { id = 9119642644, from = 0.01, to = 2.81, volume = 5.00 } } },
	doors = { pitch = 1, spread = 0, takes = { { id = 9114305290, from = 0.57, to = 2.83, volume = 1.14 } } },
}

return SoundBook
