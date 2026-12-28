--!strict
-- What the phone lends each app (Phone/Handset), and what an app is.

export type Mine = { id: string, finish: string?, uid: number, level: number }
export type Host = {
	screen: Frame, -- all of the screen that's the app's
	size: Vector2, -- how big that is
	wide: boolean, -- the phone's on its side
	touch: boolean,
	skin: Color3, -- the player's own
	calm: () -> boolean,
	pets: () -> { Mine }, -- theirs, finest first; one lent by Orin if they have none yet
	pet: () -> Mine, -- the one they're playing with
	choose: (Mine) -> (),
	pic: (parent: Instance, id: string, finish: string?) -> GuiObject, -- a pet's picture
	icon: (parent: Instance, name: string) -> (),
	best: (what: string) -> number,
	rival: (what: string) -> (string?, number), -- who else here has the best, and what it is
	begin: (what: string) -> (),
	score: (what: string, n: number) -> boolean, -- true: their best yet
	sound: (name: string, how: any?) -> (),
	loop: (name: string, parent: Instance) -> Sound,
}
export type App = {
	name: string,
	open: (Host) -> (),
	step: (now: number, dt: number) -> (),
	close: () -> (),
	pause: (() -> ())?,
	key: (() -> boolean)?, -- Space, or A: what a tap would do
	news: ((e: any) -> ())?,
}

return {}
