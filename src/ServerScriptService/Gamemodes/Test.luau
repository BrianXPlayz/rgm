local module = {}

local rStorage = game:GetService("ReplicatedStorage")
local sStorage = game:GetService("ServerStorage")
local events = rStorage:WaitForChild("Events")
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
	local mainSequence = function()	
		-- Main sequence
		
	end
	local start = function()
		-- Starting sequence
		local char = plr.Character or plr.CharacterAdded:Wait()
		repeat
			char.CharacterHandler:WaitForChild("StateManager").SetState:Fire("Ultimate")
			char.CharacterHandler:WaitForChild("StateManager").SetLastIdle:Fire("Ultimate")
			task.wait()
		until char.CharacterState.Value == "Ultimate"

		local startTime = game.Workspace:GetServerTimeNow() + 2.5
		events.Gamemodes.Scene:FireClient(plr, "ReadyGo")
		repeat
			task.wait()
		until game.Workspace:GetServerTimeNow() >= startTime
		tracker:Resume(startTime)

		repeat
			char.CharacterHandler:WaitForChild("StateManager").SetState:Fire("Idle")
			char.CharacterHandler:WaitForChild("StateManager").SetLastIdle:Fire("Idle")
			task.wait()
		until char.CharacterState.Value == "Idle"
		
		task.spawn(mainSequence)
	end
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
		Start = start,
		Update = update,
		OnEnd = cleanup,
	}
	
	sequences[plr] = returnSequence
	return returnSequence
end

return module