-- Simple Badge Awarder v1
-- Made By @spakadan

local BadgeService = game:GetService("BadgeService")
local Players = game:GetService("Players")

local module = {}

function module.AwardBadgeToPlayer(playerID, BadgeID)
	local success, badgeInfo = pcall(function()
		return BadgeService:GetBadgeInfoAsync(BadgeID)
	end)
	
	if success then
		if badgeInfo.isEnabled == true then
			local awarded, errorMessage = pcall(BadgeService.AwardBadgeAsync, BadgeService, playerID, BadgeID)
			if not awarded then
				warn("Error while awarding badge:", errorMessage)
			end
		end
	else
		warn("Error while fetching badge info: " .. badgeInfo)
	end
end

return module