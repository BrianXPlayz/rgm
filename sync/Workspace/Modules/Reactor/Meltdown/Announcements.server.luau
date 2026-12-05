
-- i was too lazy to mess with the parent script so cope
-- @Enpassant_Altacc2
-- optimization demon rein blessed this script
const RS = game:GetService("ReplicatedStorage")
const DisasterVars = RS:WaitForChild("DisasterValues")
const TotalTime = DisasterVars:WaitForChild("TotalTime")
const rLogs = require(script.Parent.Parent.Logs)

local startOfWindowPlayed = false
local twoMinutesPlayed = false
local oneMinutePlayed = false
local overPlayed = false

TotalTime.Changed:Connect(function(newTime)
	if newTime > 120 then twoMinutesPlayed = false end
	if newTime > 60 then oneMinutePlayed = false end
	if newTime > 0 then overPlayed = false end
	
	if not startOfWindowPlayed then 
		startOfWindowPlayed = true
		-- STARTT ANNOUNCEMENT
		rLogs.MakeEntry("Shutdown window active. And if you sell, we <b>THROW YOU IN THE CORE.</b>", Color3.new(0, 1, 0))
	elseif newTime < 0 and not overPlayed then
		overPlayed = true
		-- OVER ANNOUNCEMENT
		rLogs.MakeEntry("ruh roh.", Color3.new(1, 0, 1))
	elseif newTime < 60 and not oneMinutePlayed then
		oneMinutePlayed = true
		-- 1 MINUTE ANNOUNCEMENT
		rLogs.MakeEntry("Last minute. CHOP CHOP BEFORE YOU GET <b>CHOP CHOPPED.</b>", Color3.new(1, 0, 0))
	elseif newTime < 120 and not twoMinutesPlayed then
		twoMinutesPlayed = true
		-- 2 MINUTE ANNOUNCEMENT
		rLogs.MakeEntry("2 minutes until shutdown expiration.", Color3.new(1, 1, 0))
	end
end)