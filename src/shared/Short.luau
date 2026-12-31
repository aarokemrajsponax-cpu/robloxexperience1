--!strict
-- Numbers and times, said briefly: $12.4M, 2:05.

local Short = {}

local UNITS = { { 1e15, "Q" }, { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } } :: { { any } }

function Short.number(n: number): string
	for _, u in UNITS do
		if n >= u[1] then
			local v = n / u[1]
			local text = if v >= 100 then string.format("%d", math.floor(v)) elseif v >= 10 then string.format("%.1f", math.floor(v * 10) / 10) else string.format("%.2f", math.floor(v * 100) / 100)
			-- (1.50K reads better as 1.5K, and 2.00K as 2K.)
			if string.find(text, ".", 1, true) then
				text = string.gsub(string.gsub(text, "0+$", ""), "%.$", "")
			end
			return text .. u[2]
		end
	end
	return if n < 10 and n % 1 > 0.04 then string.format("%.1f", math.floor(n * 10) / 10) else tostring(math.floor(n))
end

-- "1,250,000": for odds, where every figure counts. Rounded to a few of them.
function Short.count(n: number): string
	local step = if n < 1000 then 1 else 10 ^ (math.floor(math.log10(n)) - 1)
	local text = tostring(math.floor(math.floor(n / step + 0.5) * step + 0.5))
	local out = string.gsub(string.reverse(text), "(%d%d%d)", "%1,")
	return (string.gsub(string.reverse(out), "^,", ""))
end

-- Every figure of it: "12,345".
function Short.exact(n: number): string
	local out = string.gsub(string.reverse(tostring(math.floor(n))), "(%d%d%d)", "%1,")
	return (string.gsub(string.reverse(out), "^,", ""))
end

function Short.money(n: number): string
	return "$" .. Short.number(n)
end

function Short.time(seconds: number): string
	local s = math.max(0, math.ceil(seconds))
	if s >= 3600 then
		return string.format("%d:%02d:%02d", s // 3600, s // 60 % 60, s % 60)
	end
	return string.format("%d:%02d", s // 60, s % 60)
end

-- "a Biscuit Pup", "an Ember Dragon"; at the start of a line, "An Ember Dragon".
function Short.one(name: string, first: boolean?): string
	local an = string.find(name, "^[AEIOUaeiou]") ~= nil
	return (if first then (if an then "An " else "A ") else (if an then "an " else "a ")) .. name
end

-- With a capital at the front.
function Short.first(text: string): string
	return string.upper(string.sub(text, 1, 1)) .. string.sub(text, 2)
end

return Short
