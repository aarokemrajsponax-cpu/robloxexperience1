--!strict
-- Every realm there is to fly through, by name (Shared/Climb says which, in what order). One that isn't there is
-- the clouds.

local RealmKit = require(script.Parent.RealmKit)
local Fire = require(script.Parent.Lands.Fire)
local Ladder = require(script.Parent.Lands.Ladder)
local Near = require(script.Parent.Lands.Near)
local Strange = require(script.Parent.Lands.Strange)
local Hidden = require(script.Parent.Lands.Hidden)

local Realms = {}

Realms.all = {} :: { [string]: RealmKit.Realm }
for _, set in { Near, Fire, Ladder, Strange, Hidden } :: { { [string]: RealmKit.Realm } } do
	for name, realm in set do
		Realms.all[name] = realm
	end
end

function Realms.get(name: string): RealmKit.Realm
	return Realms.all[name] or Realms.all.Clouds
end

return Realms
