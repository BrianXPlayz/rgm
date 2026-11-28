local module = {}

local rStorage = game:GetService("ReplicatedStorage")
local sStorage = game:GetService("ServerStorage")
local Scorer = require(game:GetService("ServerScriptService"):WaitForChild("Scorer"))

local trackers = Scorer:GetLink()
local sequences = {} -- [plr] = thread

function mainSequence(plr)
	local facility = game.Workspace.Facilities:WaitForChild(plr.Name)
	
	
end

function module.Start(plr)
	if sequences[plr] then
		return
	end
	
	sequences[plr] = task.spawn(mainSequence, plr)
end

function module.Update(plr)
	-- Ticks for integrity regen/damage and power gen
	local returnVal = {}
	
	return returnVal
end

function module.OnEnd(plr)
	if sequences[plr] then
		task.cancel(sequences[plr])
		sequences[plr] = nil
	end
end

return module