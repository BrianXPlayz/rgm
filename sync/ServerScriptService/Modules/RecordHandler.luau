local module = {}

-- discount BCEGC DFG handler
-- Services
const rStorage = game:GetService("ReplicatedStorage")
const sStorage = game:GetService("ServerStorage")
const sScriptService = game:GetService("ServerScriptService")
const Players = game:GetService("Players")
const HTTPService = game:GetService("HttpService")

-- Config
const SaveSections = false
const SaveAmount = 20

-- Modules
local DSHandler = require(rStorage.DataStoreHandler)

function module.SubmitScore(plr, info, old)
	-- Checks
	if typeof(info) ~= "table" then
		return -- Not a records
	end
	
	-- Prevent data loss
	info.Player = plr.UserId -- For datastore purposes
	
	local id = HTTPService:GenerateGUID(false)
	if not old then
		DSHandler.UpdateValue(plr, "PendingRecords", function(existing)
			table.insert(existing, {
				Object = info,
				UniqueID = id,
				-- add stuff if need be
			})
			return existing
		end)
	end
	
	local returnState = {}
	
	-- Trimming layers
	if not SaveSections then
		info.Stats = nil
	end
	
	-- Set a lamp for the mode (WIP!)
	local mode = info.Gamemode
	
	-- Actually submit score.
	DSHandler.UpdateTableValue(plr, "Records", mode, function(original)
		-- for loop across the table
		local index = nil
		for rank, record in ipairs(original) do
			if record.Player == info.Player and record.Date == info.Date then
				index = rank
				return original -- Don't even readd a dupe
			end
			
			if info.RankPoints > record.RankPoints then
				index = rank
				break
			elseif info.RankPoints == record.RankPoints then
				if info.TotalTime <= record.TotalTime then
					index = rank
					break
				end
			end
		end
		
		-- INDEX? sleep for a total of 800 hours a day
		if index == nil then
			index = #original + 1
		end
		returnState.PersonalRank = (index <= 20 and index) or false
		
		table.insert(original, index, info)
		
		-- perish old ones
		while #original > SaveAmount do
			table.remove(original, #original)
		end
		
		return original
	end)
	
	-- Compare to world standings
	local wrState = DSHandler.SetWorldRecord(mode, info)
	if wrState.Success then
		returnState.WorldRank = wrState.WorldRank
	end
	returnState.Success = wrState.Success
	
	if returnState.Success then
		-- Since record submitted successfully, not pending anymore
		DSHandler.UpdateValue(plr, "PendingRecords", function(existing)
			for i = #existing, 1, -1 do
				if existing[i].UniqueID == id then
					-- Remove this record from pending
					table.remove(existing, i)
				end
			end
			return existing
		end)
	end
	
	return returnState
end

-- Resubmitting lost records
function playerAdded(plr)
	local pending = DSHandler:GetValue(plr, "PendingRecords")
	if not pending or #pending == 0 then return end

	local done = {}
	for i = #pending, 1, -1 do
		local entry = pending[i]
		local success, res = pcall(module.SubmitScore, plr, entry.Object, true)
		if type(res) == "table" and res.Success then
			table.insert(done, entry.UniqueID)
		end
	end

	-- 3. short lock: remove ONLY what completed
	DSHandler.UpdateValue(plr, "PendingRecords", function(existing)
		for i = #existing, 1, -1 do
			if table.find(done, existing[i].UniqueID) then
				table.remove(existing, i)
			end
		end
		return existing
	end)
end

for i, v in ipairs(Players:GetPlayers()) do
	task.spawn(playerAdded, v)
end
Players.PlayerAdded:Connect(playerAdded)

return module