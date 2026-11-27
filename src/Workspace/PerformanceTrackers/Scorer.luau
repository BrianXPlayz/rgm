--[[
*THE SCORER*

One place to require scoring from. Missions and disasters never share a place, so this
works out which one this place runs (from MissionInfo), then requires only that one.
]]

local rStorage = game:GetService("ReplicatedStorage")
local sScriptService = game:GetService("ServerScriptService")

local mInfo = require(rStorage.Modules.Databases.MissionInfo)
local tpHandler = require(sScriptService.Modules.TPHandler)

local placeName = tpHandler:GetNameFromID(game.PlaceId)
local isMission = placeName ~= nil and #mInfo:GetMissionsInPlace(placeName) > 0

-- Resolved once, synchronously, right here at module load -- NOT inside a metamethod,
-- since __index can never yield, even for something (like WaitForChild) that resolves instantly.
local implementation = require(script.Parent:WaitForChild(isMission and "MissionScorer" or "DisasterScorer"))

-- Functions only one scorer has; calling them on the other just returns nil
local typeSpecific = {
	CreditPanel = true,
	GetOrigins = true,
}

local Scorer = setmetatable({Type = isMission and "Mission" or "Disaster"}, {__index = implementation})
for name in pairs(typeSpecific) do
	if implementation[name] == nil then
		Scorer[name] = function()
			return nil
		end
	end
end

return Scorer
