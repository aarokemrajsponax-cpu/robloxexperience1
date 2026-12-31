--!strict
-- A pet or a cocoon is a couple of hundred parts, and only the first of each sort is made one part at a time. Every
-- other one just like it is a copy of that: Roblox copies a whole model many times quicker than a script can make it.

local Again = {}

local MOST = 24 -- kept at once: whichever were wanted last
local PART = "\0part" -- (in a plan: which of the model's own pieces goes here)
type Kept = { key: string, model: Model, plan: any, names: { string } }
local kept: { Kept } = {}

-- What came with a model (its joints, and so on), with the number of each piece in it in place of the piece.
local function plan(v: any, model: Instance, list: { Instance }): any
	if typeof(v) == "Instance" then
		return { [PART] = if v == model then 0 else table.find(list, v) }
	elseif type(v) == "table" then
		local out = {}
		for k, x in v do
			out[k] = plan(x, model, list)
		end
		return out
	end
	return v
end
local function fill(v: any, model: Instance, list: { Instance }): any
	if type(v) ~= "table" then
		return v
	end
	local n = v[PART]
	if n then
		return if n == 0 then model else list[n]
	end
	local out = {}
	for k, x in v do
		out[k] = fill(x, model, list)
	end
	return out
end

-- (What it goes by is that a copy's pieces come in the order the first one's did.)
local function same(list: { Instance }, names: { string }): boolean
	for n, d in list do
		if d.Name ~= names[n] then
			return false
		end
	end
	return #list == #names
end

-- Whether another of these would be quick.
function Again.has(key: string): boolean
	for _, k in kept do
		if k.key == key then
			return true
		end
	end
	return false
end

-- `key`: all there is to tell one sort from another. `build`: makes one. It hands back a table with the `model` in it,
-- and whatever else goes with that.
function Again.make<T>(key: string, build: () -> T): T
	for n, k in kept do
		if k.key == key then
			table.remove(kept, n)
			table.insert(kept, k)
			local model = k.model:Clone()
			local list = model:GetDescendants()
			if same(list, k.names) then
				return fill(k.plan, model, list)
			end
			return build()
		end
	end
	local new: any = build()
	if not Again.has(key) then
		local list, names = new.model:GetDescendants(), {}
		for n, d in list do
			names[n] = d.Name
		end
		table.insert(kept, { key = key, model = new.model:Clone(), plan = plan(new, new.model, list), names = names })
		if #kept > MOST then
			(table.remove(kept, 1) :: Kept).model:Destroy()
		end
	end
	return new
end

return Again
