--!strict
-- Building things a bit at a time. The two hundred parts of one fine pet, a base full of them, the four cocoons of
-- a new round: each of those made all in one frame is a freeze that somebody on a phone sees. What's made through
-- here stops once the frame has done its share and carries on in the next, out of sight until it's whole.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(ReplicatedStorage.Shared.Kit)

local Spare = {}

local SHARE = 0.003 -- seconds of building in one frame, all of it together
local COVERED = 0.012 -- ...and while there are doors shut over the whole screen

-- `asked`: the last frame somebody wanted it. `on`: what it's to go on; if that's gone, nobody does.
type Job = { thread: thread, whole: boolean, made: any, asked: number, on: Instance? }
local jobs: { [string]: Job } = {}
local queue: { Job } = {}
local working: Job? = nil
local share, spent, from, frame = SHARE, 0, 0, 0

-- (Every part that's made stops here first: Shared/Kit.)
local function rest()
	local job = working
	if job and spent + (os.clock() - from) >= share and coroutine.running() == job.thread then
		coroutine.yield()
	end
end

local function start(build: () -> any): Job
	local job: Job = { thread = nil :: any, whole = false, made = nil, asked = frame }
	job.thread = coroutine.create(function()
		job.made = build()
	end)
	return job
end
-- True once it's done.
local function work(job: Job): boolean
	if spent < share then
		working, from = job, os.clock()
		Kit.rest = rest
		local ok, why = coroutine.resume(job.thread)
		Kit.rest = nil
		working = nil
		spent += os.clock() - from
		job.whole = coroutine.status(job.thread) == "dead"
		if not ok then
			error(why, 0)
		end
	end
	return job.whole
end

-- Makes something, and hands it over the moment it's whole. nil: not yet, ask again next frame. (`key`: what it
-- is. Whatever nobody asks for any more is dropped.)
function Spare.make<T>(key: string, build: () -> T): T?
	if working then
		return build() -- (part of something that's already being made a bit at a time)
	end
	local job = jobs[key]
	if not job then
		job = start(build)
		jobs[key] = job
	end
	job.asked = frame
	local ok, why = pcall(work, job)
	if job.whole then
		jobs[key] = nil
	end
	if not ok then
		error(why, 0)
	end
	return if job.whole then job.made else nil
end

-- Does something as soon as there's time for it, which may well be now: a picture in a menu, say, that the menu
-- needn't wait for. (`on`: what it's for.)
function Spare.later(on: Instance, build: () -> ())
	if working then
		build()
		return
	end
	local job = start(build)
	job.on = on
	if #queue > 0 or not work(job) then
		table.insert(queue, job)
	end
end

-- A new frame, with time of its own. `covered`: nothing of the world can be seen just now.
function Spare.frame(covered: boolean)
	frame += 1
	share, spent = if covered then COVERED else SHARE, 0
	for key, job in jobs do
		if job.asked < frame - 3 then
			jobs[key] = nil
			coroutine.close(job.thread)
		end
	end
	while queue[1] and spent < share do
		local job = queue[1]
		if job.on and job.on.Parent and not work(job) then
			break
		end
		table.remove(queue, 1)
	end
end

return Spare
