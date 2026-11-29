local module = {}

local rStorage = game:GetService("ReplicatedStorage")
local sStorage = game:GetService("ServerStorage")
local Scorer = require(game:GetService("ServerScriptService"):WaitForChild("Scorer"))
local facilityPack = require(game:GetService("ServerScriptService"):WaitForChild("FacilityPack"))

local trackers = Scorer:GetLink()
local sequences = {} -- [plr] = copy

function module.Initiate(tracker)
	local plr = tracker.Player
	if sequences[plr] then
		return
	end
	
	local facility = game.Workspace.Facilities:FindFirstChild(plr.Name)
	if not facility then
		return
	end
	local handler = facilityPack.Initiate(facility)
	
	local connections = {}
	
	-- Generate everything that the scorer needs to see.
	local mainSequence = task.spawn(function()
		-- MAIN SEQUENCE
		
	end)
	local function update()
		local retState = {
			Power = 0,
			Integrity = 0
		}
		
		return retState
	end
	local function cleanup()
		for i, v in pairs(connections) do
			v:Disconnect()
		end
		task.cancel(mainSequence)
		sequences[plr] = nil
	end
	local returnSequence = {
		Update = update,
		OnEnd = cleanup,
	}
	
	sequences[plr] = returnSequence
	return returnSequence
end

return module