local gameId = game.GameId
-- 6326668295 = Testing Grounds
-- 5006638890 = Main Game

local places = {
	Main = {
		[6326668295] = 18672839505,
		[5006638890] = 14501033532
	},
	["Combat Testing Place"] = {
		[6326668295] = 119153693706182,
		[5006638890] = 14950593610
	},
	["Tutorial / Mission Template"] = {
		[6326668295] = 119557075944953,
		[5006638890] = 115857043080825
	},
	-- and so on and so on
}
local tpService = game:GetService("TeleportService")
local module = {}

function module:GetIDFromName(name)
	return places[name][gameId]
end
function module:GetNameFromID(name)
	for i, tab in pairs(places) do
		if tab[gameId] == game.PlaceId then
			return i
		end
	end
	return nil
end
function module.Teleport(placeName, list, options)
	if typeof(list) == "Instance" then
		list= {list} -- Used for the TPAsync to work with only 1 player
	elseif typeof(list) ~= "table" then
		return nil -- Invalid player list
	end
	
	local stat = nil
	for i = 1, 10 do
		local success, _ = pcall(function()
			tpService:TeleportAsync(places[placeName][gameId], list, options)
		end)
		if success then
			stat = success
			break
		end
		task.wait(0.5)
	end
	return stat
end

return module