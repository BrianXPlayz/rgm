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
local modeModule = require(rStorage.Modules.Databases.ModeInfo)
local rankModule = require(rStorage.Modules.RankHandler)
local rankInfo = rankModule:GetRanks()
local modeInfo = modeModule:GetModes()

function module.CalcLicensedRank(plr)
	local records = DSHandler:GetValue(plr, "Records")
	
	local expectedSum = 0 -- License Impact sum
	local actualSum = 0 -- License Impact * (Highest Rank / Rank Cap or 32)
	for gamemode, thisMode in pairs(modeInfo) do
		if thisMode.Unlisted then continue end
		
		local thisRecords = records[gamemode]
		if thisMode.License and thisMode.License <= 0 then
			continue -- Unranked
		end
		
		expectedSum += (thisMode.License or 1)
		if thisRecords == nil or #thisRecords < 1 then
			continue -- no records, so same as adding 0
		end
		
		-- Add the ((Highest Rank of High Score) / (Rank Cap or 32)) * License Impact
		actualSum += thisRecords[1].RankPoints
			and math.clamp((thisRecords[1].RankPoints / (thisMode.RankCap or 32)), 0, 1) -- obviously capped
			* (thisMode.License or 1)
	end
	
	-- TODO: Master Test cap
	local cap = 32
	local dummyValues = { -- This would read off actual Datastore
		["Master"] = false,
		["International Master"] = false,
		["Grandmaster"] = false
	}
	for i, v in pairs(dummyValues) do
		-- Convert Master Test info to a cap
		if v == false then -- Capped at min(current cap, new cap)
			cap = math.min(cap, rankInfo[i].Threshold - 0.001)
		end
	end
	
	-- Maximum is GM if you max rank everything
	DSHandler.SetValue(plr, "LicensedRank", math.min(actualSum/expectedSum * 32, cap))
	DSHandler.SetValue(plr, "UncappedLicensedRank", actualSum/expectedSum * 32)
end

function module:GetLamp(info)
	local modeI = modeInfo[info.Gamemode]
	if modeI then -- Check lamp
		local current = 1 -- Failed
		if modeI.RushGoal and info.Power >= modeI.RushGoal then
			current = 2 -- Yellowline
		end
		if info.Power >= modeI.TrueGoal then
			current = 3 -- greenline
		end
		local rTable = rankModule:GetRankList(info.Gamemode)
		if info.Rank == rTable[#rTable].Name then
			current = 4 -- Maxed
		end
		return current
	end
	return 0
end

function module.SubmitScore(plr, info, old)
	-- Checks
	if typeof(info) ~= "table" then
		return -- Not a records
	end
	if info.Gamemode == nil then
		return
	end
	if info.Ranked == false then
		return { -- fake result
			Success = true,
			WorldRank = false,
			PersonalRank = false,
		}
	end
	if modeInfo[info.Gamemode] == nil or modeInfo[info.Gamemode].Unlisted then
		return {
			Success = false,
			WorldRank = false,
			PersonalRank = false
		}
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
	local target = module:GetLamp(info)
	DSHandler.UpdateTableValue(plr, "Lamps", info.Gamemode,
		function(original: number)
			-- Never downgrade a lamp
			return math.max(original, target)
		end
	)
	
	-- Actually submit score.
	DSHandler.UpdateTableValue(plr, "Records", info.Gamemode, function(original)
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
	local wrState = DSHandler.SetWorldRecord(info.Gamemode, info)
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
	
	task.spawn(module.CalcLicensedRank, plr)
	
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
	
	task.spawn(module.CalcLicensedRank, plr)
	
	-- Reassign lamps
	local records = DSHandler:GetValue(plr, "Records")
	DSHandler.UpdateValue(plr, "Lamps", function(lamps)
		for mode, info in pairs(records) do
			if #info > 0 then
				local target = module:GetLamp(info[1])
				lamps[mode] = math.max(lamps[mode], target)
			end
		end
		return lamps
	end)
end

for i, v in ipairs(Players:GetPlayers()) do
	task.spawn(playerAdded, v)
end
Players.PlayerAdded:Connect(playerAdded)

return module