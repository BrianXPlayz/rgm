local module = {}

local Players = game:GetService("Players")
local TPService = game:GetService("TeleportService")

local schema = {
	AutoCrash = {},
	Difficulty = "Standard",
	StrideMode = false,
	Unranked = false
}
local validation = {
	AutoCrash = "table",
	Difficulty = "string",
	StrideMode = "boolean",
	Unranked = "boolean"
}

local choices = {} -- Actual players' choices

function deepClone(origin)
	if type(origin) ~= "table" then
		return origin
	end
	local newTable = {}
	
	for i, v in pairs(origin) do
		if type(v) == "table" then
			newTable[i] = deepClone(v)
		else
			newTable[i] = v
		end
	end
	
	return newTable
end

function module:GetSchema()
	return deepClone(schema)
end

if not game:GetService("RunService"):IsServer() then
	return module -- Client only needs to fetch the default schema
end

-- Player logic
function onPlayer(plr)
	aggregate = nil
	
	-- Basic copy of default settings
	choices[plr] = module:GetSchema()
	
	local joinData = plr:GetJoinData()
	if joinData.TeleportData and joinData.TeleportData.MissionSettings then
		-- Update with saved preferences (in a mission)
		module:Update(plr, joinData.TeleportData.MissionSettings)
		choicesLock[plr] = choices[plr]
		return -- Don't overwrite their choices
	end
end
Players.PlayerAdded:Connect(onPlayer)

for i, v in pairs(Players:GetPlayers()) do
	onPlayer(v)
end

function removePlayer(plr)
	choices[plr] = nil
	aggregate = nil
end
Players.PlayerRemoving:Connect(removePlayer)

function module:Update(plr, key, value)
	-- Update a player's run settings that are TRANSIENT
	if choices[plr] == nil then
		return -- left
	end
	
	-- Actually update
	if key == nil and type(value) == "table" then
		-- Assume this is a FULL UPDATE
		for i, v in pairs(value) do
			module:Update(plr, i, v)
		end
	elseif type(key) == "table" then
		-- weird overloaded constructor
		for i, v in pairs(key) do
			module:Update(plr, i, v)
		end
	elseif choices[plr] and (value == nil or (validation[key] and typeof(value) == validation[key])) then
		choices[plr][key] = value
	end
	
	-- Mark aggregate as updated
	aggregate = nil
end
game:GetService("ReplicatedStorage"):WaitForChild("Events"):WaitForChild("Gamemodes"):WaitForChild("SettingVote").OnServerEvent:Connect(function(plr, ...)
	module:Update(plr, ...)
end)

function module:GetValues(plr)
	if plr == nil then
		return choices
	end
	-- Return the last ACTIVE set of values for the player
	return choices[plr]
end

function module:GetAggregate()
	-- Returns {Preference = {Player1sChoice = theirChoice, etc.}}
	if aggregate then
		return aggregate -- Cached + no update
	end
	
	local reaggregate = {} -- Reset aggregate cache
	for plr, prefs in pairs(choices) do
		for key, value in pairs(prefs) do
			if not reaggregate[key] then
				reaggregate[key] = {}
			end
			reaggregate[key][plr.Name] = value
		end
	end
	
	aggregate = reaggregate -- Prevents a race condition, even if recalc req'd
	
	return aggregate
end

return module