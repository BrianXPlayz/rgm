local module = {}

--[[
*THE MISSION SCORER*

This is a CORE SCRIPT, and if you mess this up, I'll be very mad...

The shared tracker and voting logic lives in ScorerBase. This only has what's unique to missions.
]]


-- Variables
local rStorage = game:GetService("ReplicatedStorage")
local lValues = rStorage:FindFirstChild('LevelValues')
if not lValues then
	return module
end

local ScorerBase = require(script.Parent.ScorerBase)
local mInfo = require(rStorage.Modules.Databases.MissionInfo)
local RunSettings = require(rStorage.Modules.RunSettings)

local scorer = nil
scorer = ScorerBase.new({
	VoteTypes = {"Fail", "Finish", "Restart"}, -- Fail is checked first, so Finish can tell
	Setup = function(self)
		self.Mission = lValues.MissionName.Value
		self.Campaign = lValues.Campaign.Value
		self.Chapter = lValues.Chapter.Value
		local prefs = RunSettings:GetValues(self.Player)
		self.QuitCriteria = prefs and prefs.AutoCrash
		self.EventInfo = mInfo:GetInfo(
			lValues.Campaign.Value,
			lValues.Chapter.Value,
			lValues.MissionName.Value
		)
		self.Difficulty = lValues.Difficulty.Value
		if self.Difficulty == "Assist" then -- 3 extras
			self.ExtraRewinds = 3
		end
		self.Criteria = self.EventInfo["Scoring"]
	end,
	OnFinish = function(self)
		-- Special effects
		local val = 0
		if self.Score == 100000 then
			val = 2
		else -- Check for a CC
			val = nil -- No chain scoring
			for i, data in ipairs(self.Stats) do
				if data.ComboBreaks then
					if val == nil then
						val = true -- A Complete Chain does exist.
					end
					if data.ComboBreaks ~= 0 then
						val = false -- No CC
						break
					end
				end
			end
			if val == nil or val == false then
				val = 0 -- CC doesn't exist or wasn't achieved
			else
				val = 1 -- CC!
			end
		end
		if self.Alive then
			rStorage.Events.FunnelServer:Fire(self.Player, "Onboarding", 12)
		end
		rStorage.Events.Missions.Finished:FireClient(self.Player, self.Alive, val)
		
		-- Finishing is a vote, and failing also votes to fail
		if self.Alive ~= true then
			scorer:Vote(self.Player, "Fail", true, true)
		end
		if scorer:Vote(self.Player, "Finish", true, true) then
			rStorage.Events.Notification:FireAllClients(
				self.Player.Name..(self.Alive and " finished!" or " failed!"),
				string.format("%*/%* players done!", scorer:CountVotes("Finish"), #scorer:GetTrackers())
			)
			scorer:CheckVotes()
		end
	end,
})
setmetatable(module, {__index = scorer})

function module:StartTracking()
	
	scorer:BeginTracking(function() end, function(plr)
		rStorage.Events:WaitForChild("FunnelServer"):Fire(plr, "Onboarding", 11)
	end)
end

return module
