local module = {}

--[[
*THE DISASTER SCORER*

This is a CORE SCRIPT, and if you mess this up, I'll be very mad...

basically battle tracker but lessn't
The shared tracker and voting logic lives in ScorerBase. This only has what's unique to disasters.
]]


-- Variables
local rStorage = game:GetService("ReplicatedStorage")
local sScriptService = game:GetService("ServerScriptService")
local players = game:GetService("Players")

local ScorerBase = require(script.Parent.ScorerBase)
local RunSettings = require(rStorage.Modules.RunSettings)
local mInfo = require(rStorage.Modules.Databases.MissionInfo)
local Music = require(sScriptService.Modules.Music)
local dValues = rStorage.DisasterValues
local lastEvent = nil
local scorer = nil

local origins = { -- Where to send players back to if restarting a disaster
	
}

scorer = ScorerBase.new({
	VoteTypes = {"Restart", "Skip"}, -- Restart takes priority
	Setup = function(self, disaster)
		self.Disaster = disaster
		self.EventInfo = mInfo:GetDisasterInfo(disaster)
		if self.EventInfo.EventType == "Reactor" then
			self.Category = "Reactor"
			self.ReachedOnly = true
			self.DefaultSectionWeights = {1, 0.5, 0.5} -- Used until SectionWeights is set in MissionInfo
		else
			self.Category = "Standard"
		end
		self.Criteria = mInfo:GetCriteria(self.Category)
		self.QuitCriteria = RunSettings:GetValues(self.Player).AutoCrash
		self.Panels = 0
		
		-- Add LapTimes to player
		if self.Player:FindFirstChild("LapTimes") then
			self.Player.LapTimes:Destroy()
		end
		local fold = Instance.new("Folder")
		fold.Name = "LapTimes"
		fold.Parent = self.Player
	end,
	OnCharacter = function(self, char)
		return char:WaitForChild("CharacterState").Changed:Connect(function()
			if char.CharacterState.Value == "Busy" and self.Running == true then
				self:SetRank(false)
			end
		end)
	end,
	OnTick = function(self)
		-- Update local time values
		local time = self.Stats[self.Section].Time
		local laps = self.Player:FindFirstChild("LapTimes")
		if typeof(time) ~= "number" or laps == nil then
			return nil
		end
		if laps:FindFirstChild(tostring(self.Section)) == nil then
			local numb = Instance.new("NumberValue")
			numb.Name = tostring(self.Section)
			numb.Parent = laps
		end
		laps[tostring(self.Section)].Value = time
	end,
	AdjustScore = function(self, sum)
		-- PANEL PENALTY
		if self.Category == "Reactor" then
			if dValues.EscapePanels.Value > 0 then
				self.TargetPanels = dValues.EscapePanels.Value
				sum *= math.clamp(self.Panels / self.TargetPanels, 0, 1)
			else
				sum *= 0
			end
		end
		return sum
	end,
	OnFinalize = function(self)
		if self.Player:FindFirstChild("LapTimes") then
			self.Player.LapTimes:Destroy()
		end
	end,
	OnFinish = function(self, discard)
		if discard ~= true then
			rStorage.Events.Disasters.PlayerFin:FireClient(self.Player, self, self.Shutdown)
		end
	end,
	SubmitArgs = function(self)
		return self.Disaster
	end,
	CanPass = function(voteType, trackers)
		if voteType == "Skip" then -- Only once nobody is still playing
			for i, track in ipairs(trackers) do
				if track.Active == true then
					return false
				end
			end
		end
		return true
	end,
	OnVotesChanged = function(counts, trackers)
		if counts == nil then -- not tracking anything
			dValues.SkipOK.Value = false
			dValues.Votes.Restart.Value = 0
			dValues.Votes.Quit.Value = 0
			dValues.Votes.Threshold.Value = #players:GetPlayers()
			return nil
		end
		
		local skipOK = (#trackers > 0 and dValues.Timer.Value > 0)
		for i, track in ipairs(trackers) do
			if track.Active == true then
				skipOK = false
			end
		end
		dValues.SkipOK.Value = skipOK
		dValues.Votes.Restart.Value = counts.Restart
		dValues.Votes.Quit.Value = counts.Skip
		dValues.Votes.Threshold.Value = #trackers
	end,
	OnEnd = function(options)
		if type(options) ~= "table" or options.Instant ~= true then -- Clear origins
			origins = {}
		end
	end,
})
setmetatable(module, {__index = scorer})

scorer:OnVotePassed("Restart", function()
	-- Restart the event from the beginning.
	scorer:End(nil, {Discard = true, Instant = true})
	scorer:ClearTrackers()
	
	dValues.InEvent.Value = false
	rStorage.Events.Missions.Restarting:FireAllClients()
	rStorage.Events.Regenerated.Event:Wait()
	
	-- Check for Stride Mode
	local instant = 0
	local Aggregate = RunSettings:GetAggregate()
	for plr, prefs in pairs(Aggregate.StrideMode) do
		instant = (prefs and instant + 1) or instant
	end
	instant = (instant >= math.ceil(#players:GetPlayers()/2))
	
	rStorage.Events.CoreEvents.ForceDisaster:Fire(lastEvent, instant)
end)

scorer:OnVotePassed("Skip", function()
	-- Skip to the very end of the event WITHOUT resetting!
	dValues.SkipOK.Value = false
	Music.StopSong(2)
	sScriptService.Timer.SkipToEnd:Fire()
end)

function voteEnd(plr) -- Skipping only zeroes the timers once nobody is still playing
	if scorer:Vote(plr, "Skip", true, true) == false then
		return nil -- Not in a run
	end
	
	rStorage.Events.Notification:FireAllClients(
		plr.Name.." wants to skip to the end!",
		string.format("%*/%* votes to skip to the end!", scorer:CountVotes("Skip"), #scorer:GetTrackers())
	)
	scorer:CheckVotes()
end
rStorage:WaitForChild("Events"):WaitForChild("Missions"):WaitForChild("VoteEnd").OnServerEvent:Connect(voteEnd)

function module:StartTracking(disaster)
	if type(disaster) ~= "string" or not mInfo:GetDisasterInfo(disaster) then -- Invalid disaster type
		warn("We can't track a so-called \""..tostring(disaster).."\", that thing doesn't even exist!")
		return nil
	end
	if scorer:IsTracking() then
		return nil -- Already tracking
	end
	lastEvent = disaster
	
	scorer:BeginTracking(function()
		return disaster
	end, function(plr)
		rStorage.Events.FunnelServer:Fire(plr, "Onboarding", 13)
		if plr.Character and plr.Character.PrimaryPart then
			origins[plr.Name] = plr.Character.PrimaryPart.Position
		end
	end)
	dValues.EventName.Value = disaster
end

function module:CreditPanel(plr)
	if typeof(plr) ~= "Instance" then
		return nil
	end
	for i, v in ipairs(scorer:GetTrackers()) do
		if v.Player == plr and v.Active then
			v.Panels += 1
			v:UpdateScore()
		end
	end
end

function module:GetOrigins()
	return origins
end

return module
