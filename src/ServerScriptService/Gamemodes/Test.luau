local module = {}

local rStorage = game:GetService("ReplicatedStorage")
local sStorage = game:GetService("ServerStorage")
local Scorer = require(game:GetService("ServerScriptService"):WaitForChild("Scorer"))
local facilityPack = require(game:GetService("ServerScriptService"):WaitForChild("FacilityPack"))

local trackers = Scorer:GetLink()
local sequences = {} -- [plr] = copy

function module.Initiate(plr)
	if sequences[plr] then
		return
	end
	
	local facility = game.Workspace.Facilities:FindFirstChild(plr.Name)
	if not facility then
		return
	end
	local handler = facilityPack.Initiate(facility)
	
	-- Generate everything that the scorer needs to see.
	local returnSequence = {}
	
	task.spawn(function()
		-- MAIN SEQUENCE
		
	end)
	
	sequences[plr] = returnSequence
	return returnSequence
end

return module