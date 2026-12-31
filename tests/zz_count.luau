local Load = require("./load")
local Lobby = Load.module("src/server/World/Lobby")
local W = Load.dm:GetService("Workspace")
local l = Lobby.build(W)
local n = {}
local function count(m) local c = 0 for _, d in m:GetDescendants() do if d:IsA("BasePart") then c += 1 end end return c end
for _, c in l:GetChildren() do local k = c.Name .. ":" .. c.ClassName; n[k] = n[k] or {0,0}; n[k][1] += 1; n[k][2] += if c:IsA("BasePart") then 1 else count(c) end
local list = {} for k, v in n do table.insert(list, {k, v[1], v[2]}) end table.sort(list, function(a,b) return a[3] > b[3] end)
for i = 1, 16 do if list[i] then print(list[i][1], list[i][2], list[i][3]) end end
local by = {}
for _, d in l:GetDescendants() do if d:IsA("BasePart") and not d:FindFirstAncestor("Bases") then by[d.Name] = (by[d.Name] or 0) + 1 end end
local t = {} for k, v in by do table.insert(t, {k, v}) end table.sort(t, function(a,b) return a[2] > b[2] end)
local s = "" for i = 1, 40 do s ..= t[i][1] .. " " .. t[i][2] .. ", " end print(s)
