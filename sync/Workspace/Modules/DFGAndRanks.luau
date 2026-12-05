local module = {}

local rStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local missions = require(rStorage:WaitForChild("Modules"):WaitForChild("Databases"):WaitForChild("MissionInfo"))
local DSHandler = require(rStorage:WaitForChild("DataStoreHandler"))
local badges = require(rStorage.Modules.Databases:WaitForChild("BadgeInfo"))
local rHandler = require(rStorage:WaitForChild("Modules"):WaitForChild("RankHandler"))
local values = require(rStorage:WaitForChild("Modules"):WaitForChild("ValueTables")):GetValue()
local HTTPService = game:GetService("HttpService")

local rankColors = rHandler:GetRankColors()
local campaigns = missions:GetCampaignInfo()

local DataStoreService = game:GetService("DataStoreService")
local ranks = DataStoreService:GetOrderedDataStore("Ranks")

local reacRanks = {
	{Rank = "M", Accuracy = 1},
	{Rank = "P", Accuracy = 1},
	{Rank = "S+", Accuracy = 0.975},
	{Rank = "S", Accuracy = 0.95},
	{Rank = "A+", Accuracy = 0.92},
	{Rank = "A", Accuracy = 0.85},
	{Rank = "B+", Accuracy = 0.75},
	{Rank = "B", Accuracy = 0.65},
	{Rank = "C+", Accuracy = 0.55},
	{Rank = "C", Accuracy = 0.45},
	{Rank = "D", Accuracy = 0.3},
	{Rank = "D-", Accuracy = 0.15},
	{Rank = "F", Accuracy = 0.000001},
	{Rank = "SUPER F", Accuracy = -1},
}
local normRanks = {
	{Rank = "M", Accuracy = 1},
	{Rank = "S+", Accuracy = 0.975},
	{Rank = "S", Accuracy = 0.95}, -- Relaxed requirement for Re:COMEDIC
	{Rank = "A+", Accuracy = 0.92},
	{Rank = "A", Accuracy = 0.85},
	{Rank = "B+", Accuracy = 0.75},
	{Rank = "B", Accuracy = 0.65},
	{Rank = "C+", Accuracy = 0.55},
	{Rank = "C", Accuracy = 0.45},
	{Rank = "D", Accuracy = 0.3},
	{Rank = "D-", Accuracy = 0.15},
	{Rank = "F", Accuracy = 0.000001},
	{Rank = "SUPER F", Accuracy = -1},
}
local maxSaves = {
	Story = {
		Bests = 30,
		Normal = 15,
		DFGSum = 20,
		DFG = 30,
	},
	Disaster = {
		Normal = 15,
		DFGSum = 20,
		DFG = 30,
	}
}

-- Utility function
local function deepClone(original)
	-- Define the new table for the copy
	local clone = table.clone(original) 

	-- Loop through the original table to check for table values
	-- If a table is found as a value, deep clone it to the key (index)
	for key, value in original do
		if type(value) == "table" then
			clone[key] = deepClone(value)
		end
	end

	-- Return the finalized copy of the deep cloned table
	return clone
end

function module:FetchRankColors(rank)
	repeat
		task.wait()
	until rankColors ~= nil
	-- Strip away any *
	if rank == nil then
		return rankColors
	else
		if string.find(rank, "*") then
			rank = string.sub(rank, 1, -2)
		end
		return rankColors[rank]
	end
end

function module:FetchRankInfo(rank, class)
	if rank == nil then -- fetch EVERYTHING
		if class == "Reactor" then
			return reacRanks
		else
			return normRanks
		end
	end
	
	if class == "Reactor" then
		for i, obj in ipairs(reacRanks) do
			if obj["Rank"] == rank then
				return obj
			end
		end
	else
		for i, obj in ipairs(normRanks) do
			if obj["Rank"] == rank then
				return obj
			end
		end
	end
	return nil
end

function module:CalculateRank(info)
	local checks = nil
	if info["Disaster"] then
		if missions:GetDisasterInfo(info["Disaster"]).EventType == "Reactor" then
			checks = reacRanks
		else
			checks = normRanks
		end
	else
		checks = normRanks
	end
	if checks == nil or info.Stats == nil then
		return nil
	end
	
	local rank = nil
	local lamp = 1
	-- Find lamp
	if info.Alive == true then
		lamp = 4 -- No-damage
		for i, sTable in ipairs(info.Stats) do
			if sTable.Rewinds > 0 then
				lamp = 2 -- Clear
				break
			end
			if sTable.Damage > 0 then
				lamp = 3 -- No-rewind
			end
		end
	end
	
	if checks == reacRanks then -- Different formula
		local specInfo = missions:GetDisasterInfo(info["Disaster"])
		if info["Accuracy"] == 1 then -- X-Rank!!!
			rank = "P"
			lamp = 5
			if info["Score"] == 100000 then -- M-Rank!!!
				rank = "M"
				lamp = 6
			end
		else
			for i, obj in ipairs(checks) do
				if obj["Accuracy"] <= info["Accuracy"] then
					rank = obj["Rank"]
					break
				elseif i == #checks then -- desperation
					rank = obj["Rank"]
				end
			end
		end
	else -- Normal accuracy-based scoring
		if info["Accuracy"] == 1 then -- X-Rank!!!
			lamp = 5
		end
		for i, obj in ipairs(checks) do
			if obj["Accuracy"] <= info["Accuracy"] then
				rank = obj["Rank"]
				break
			elseif i == #checks then -- desperation
				rank = obj["Rank"]
			end
		end
	end
	
	if info.Alive == false then
		lamp = 1
	end
	
	if rank then
		return rank, lamp
	else
		return nil
	end
end

function module.Recalculate(plr, file)
	local keysToRecalc = {
		"DisasterRecords",
		"DisasterRecentRecords",
		"StoryRecords",
		"StoryRecentRecords"
	}
	for index, key in ipairs(keysToRecalc) do
		-- Atomic: sortBigOne yields (task.wait) while walking the table, so a
		-- plain get-then-set leaves the key unlocked for the whole walk. Any
		-- concurrent write to this key during that window would be silently
		-- overwritten once this loop iteration finally calls SetValue.
		-- UpdateValue holds the key's lock across the entire read-mutate-write.
		DSHandler.UpdateValue(plr, key, function(target)
			local function sortBigOne(object, prevKey)
				if typeof(object) == "table" and object[1] ~= nil and object["Overall"] == nil then -- table of records
					for name, val in ipairs(object) do
						if typeof(val) == "table" then -- Considerable
							if val["Disaster"] then
								if val["SRankScore"] == nil then
									val["SRankScore"] = 100000 -- A temporary measure
								end
								val["Rank"] = module:CalculateRank(val)
								val["DFG"], val.DFGBonuses = module:CalcResultDFG(val, val["Disaster"])
							elseif val["Campaign"] and val["Chapter"] and val["Mission"] then
								val["Rank"] = module:CalculateRank(val)
								val["DFG"], val.DFGBonuses = module:CalcResultDFG(val, val["Campaign"], val["Chapter"], val["Mission"])
							end
						end
					end
				elseif type(object) == "table" then -- bigger table
					for name, val in pairs(object) do
						sortBigOne(val, name)
						if not prevKey then
							task.wait()
						end
					end
				end
			end
			sortBigOne(target)
			return target
		end, file)
	end
end

function module.SlowReassign(plr, file) -- Double-check the player's records
	local dSorted = {}
	local mSorted = {}
	
	local function sortBigOne(obj, isDis) -- Sort a records table to get all recents
		if typeof(obj) == "table" and obj[1] ~= nil and obj["Overall"] == nil then -- actual, you know, results table
			for pos, val in ipairs(obj) do
				if val["Ranked"] == false then
					task.wait() -- Not actually ranked
					continue
				end

				-- Sort this into where it belongs.
				local index = 1
				if isDis then
					for i = 1, #dSorted do -- Loop through the current list of disasters...
						if val["Date"] > dSorted[i]["Date"] then -- More recent than that item!
							table.insert(dSorted, val, index)
							break
						end
						index = i + 1 -- Will return an out-of-range value if not in range!
					end
				else
					for i = 1, #mSorted do -- Loop through the current list of missions...
						if val["Date"] > mSorted[i]["Date"] then -- More recent than that item!
							table.insert(mSorted, val, index)
							break
						end
						index = i + 1 -- Will return an out-of-range value if not in range!
					end
				end
			end
		else
			for name, val in pairs(obj) do
				sortBigOne(val, isDis)
				task.wait()
			end
		end
	end
end

function module.SubmitScore(plr, obj, mName, file, old) -- Submit a DFG score
	obj = DSHandler.Serialize(obj)
	if not file then
		file = DSHandler:GetCurrentFile(plr)
	end
	
	local class = "Normal"
	if obj.Category == "Reactor" or (obj["Disaster"] and missions:GetDisasterInfo(obj["Disaster"])) then -- Base game mission
		class = missions:GetDisasterInfo(obj.Disaster).EventType
	elseif obj["Campaign"] == nil or obj["Chapter"] == nil then
		return nil -- invalid
	end
	
	-- Set a pending flag
	local id = HTTPService:GenerateGUID(false)
	if not old then
		DSHandler.UpdateValue(plr, "PendingRecords", function(existing)
			table.insert(existing, {
				Object = obj,
				MissionName = mName,
				UniqueID = id,
				-- add stuff if need be
			})
			return existing
		end, file)
	end
	
	local state = {}
	state.Success = true
	local oldDFG = DSHandler:GetValue(plr, "DFGPoints")
	
	obj["DFG"] = module:CalcResultDFG(obj, obj["Campaign"], obj["Chapter"], obj["Mission"])
	obj.Criteria = nil
	obj.Thresholds = nil
	
	-- Actually set stuff
	local mainKey = "Disaster" -- Prefix for records to set
	local topHierarchy = {} -- 
	local hierarchy = "" -- Table keys (possibly in a table)
	local sHierarchy = {} -- Search hierarchy for lamps
	if obj.Mission then
		mainKey = "Story"
		hierarchy = {obj["Campaign"], obj["Mission"], obj.Difficulty}
		if obj["Chapter"] ~= "" then
			hierarchy = {obj["Campaign"], obj["Chapter"], obj["Mission"], obj.Difficulty}
		end
		sHierarchy = table.clone(hierarchy)
		table.insert(sHierarchy, 1, mainKey)
		topHierarchy = table.clone(hierarchy)
		table.remove(topHierarchy, #topHierarchy)
	else
		hierarchy = {obj["Disaster"]}
		if obj.Shutdown then
			hierarchy = {obj["Disaster"], "Shutdown"}
		else
			hierarchy = {obj["Disaster"], "Base"}
		end
		sHierarchy = {mainKey, obj.Disaster}
		topHierarchy = hierarchy
	end
	
	-- First, update the lamp...
	local _, lamp = module:CalculateRank(obj)
	if mainKey == "Disaster" and obj.Category == "Reactor" then -- Disaster
		DSHandler:UpdateTableValue(plr, "Lamps", sHierarchy, function(origin)
			if lamp > origin[1] then
				origin[1] = lamp
			end
			if obj.Section > origin[2] then
				origin[2] = obj.Section
			end
			return origin
		end, file)
	else -- Mission
		DSHandler:UpdateTableValue(plr, "Lamps", sHierarchy, function(origin)
			if lamp > origin then
				origin = lamp
			end
			return origin
		end, file)
	end
	
	-- Set into RECENT records...
	DSHandler:UpdateTableValue(plr, mainKey.."RecentRecords", hierarchy, function(scores)
		scores = scores or {}
		-- Dupe check
		for i, v in ipairs(scores) do
			if v.Date == obj.Date and v.Player == obj.Player then
				return scores
			end
		end
		table.insert(scores, obj)
		if #scores > maxSaves[mainKey].Normal then -- Remove the 16th record if applicable
			table.remove(scores, 1)
		end
		return scores
	end, file)
	
	-- And into DFG overall.
	DSHandler:UpdateTableValue(plr, mainKey.."RecentRecords", "DFGOverall", function(dfgs)
		dfgs = dfgs or {}
		-- Sort DFG table by custom cmp
		local sortedDFG = deepClone(dfgs)
		table.sort(sortedDFG, function(a, b)
			return a.DFG > b.DFG
		end)
		local lowest = sortedDFG[#sortedDFG]
		if lowest and lowest.DFG then
			lowest = lowest.DFG
		end
		
		if (lowest and obj["Accuracy"] >= 0.9 and obj["DFG"] < lowest) or obj["Ranked"] == false then
			-- A play with >90% acc will never lower the DFG overall
			-- An unranked play won't even enter at all
			if (lowest and obj["Accuracy"] >= 0.9 and obj["DFG"] < lowest) then
				state.Safety = true
			end
		else -- Do operations on sorted DFG table
			local speedFlag = false
			if obj.Alive and obj.TotalTime and lowest and obj["DFG"] < lowest then
				-- A play with 1.2x the total time of the worst speed record that would decrease DFG
				-- also gets saved
				-- NOTE: different top-level key (SpeedRecords vs RecentRecords), so this
				-- nested lock acquisition cannot deadlock against the lock we're holding.
				local fastest = DSHandler:GetTableValue(plr, mainKey.."SpeedRecords", topHierarchy) or {}
				if class == "Reactor" then
					fastest = fastest[tostring(obj.Section)]
				elseif mainKey == "Story" then
					fastest = fastest[obj.Difficulty]
				end
				if #fastest == 0 then -- saved either way
					speedFlag = true
				else -- actually calculate
					if fastest[#fastest].TotalTime and obj.TotalTime < 1.2 * fastest[#fastest].TotalTime then
						speedFlag = true
					end
				end
			end
			if speedFlag == false then
				-- Dupe check
				for i, v in ipairs(dfgs) do
					if v.Date == obj.Date and v.Player == obj.Player then
						state.RecentRank = i
						return dfgs
					end
				end
				table.insert(dfgs, obj)
				state.RecentRank = 1
				for i, v in ipairs(sortedDFG) do -- Add the score into its rightful place.
					-- Go first based on SCORE, then TIME as a tiebreaker.
					if v then -- not a brick
						if v.DFG < obj["DFG"] then -- DEFINITIVELY above
							table.insert(sortedDFG, i, obj)
							state.RecentRank = i
							break
						elseif v.DFG == obj["DFG"] then -- POSSIBLY above
							if obj["TotalTime"] == nil or v.TotalTime >= obj["TotalTime"] then -- DEFINITELY above
								table.insert(sortedDFG, i, obj)
								state.RecentRank = i
								break
							end
						end
					end
					if i == #sortedDFG and i > 0 then -- Worst of them all
						table.insert(sortedDFG, obj)
						state.RecentRank = i + 1
					end
				end
			else -- Timed out
				state.Safety = true
			end
		end
		if #dfgs > maxSaves[mainKey].DFGSum then -- Remove the last record if applicable
			repeat
				table.remove(dfgs, 1)
			until #dfgs <= maxSaves[mainKey].DFGSum
		end
		return dfgs
	end, file)
	
	-- If applicable, add the score to the player's all-time bests.
	DSHandler:UpdateTableValue(plr, mainKey.."Records", topHierarchy, function(bests)
		local function setBests(originalList, isOverall)
			local criteria = "Score" -- Other records sorted by score
			if isOverall then
				criteria = "DFG" -- Overall records sorted by DFG
			end
			local currentRanking = 1
			for i, v in ipairs(originalList) do
				if v and v.Date == obj.Date and v.Player == obj.Player then
					-- Dupe prevention
					currentRanking = i
					if isOverall then
						state.BestRank = currentRanking
					end
					return originalList
				end
			end
			for i, v in ipairs(originalList) do -- Add the score into its rightful place.
				-- Go first based on SCORE, then TIME as a tiebreaker.
				if v then -- not a brick
					if v[criteria] < obj[criteria] then -- DEFINITIVELY above
						table.insert(originalList, i, obj)
						currentRanking = i
						break
					elseif v[criteria] == obj[criteria] then -- POSSIBLY above
						if obj["TotalTime"] == nil or v.TotalTime >= obj["TotalTime"] then -- DEFINITELY above
							table.insert(originalList, i, obj)
							currentRanking = i
							break
						end
					end
				end
				if i == #originalList and i > 0 then -- Worst of them all
					table.insert(originalList, obj)
					currentRanking = i + 1
					break
				end
			end
			
			if #originalList > maxSaves[mainKey].Normal then
				repeat -- Remove outdated records until only 15 remain
					table.remove(originalList, #originalList)
				until #originalList <= maxSaves[mainKey].Normal
				if currentRanking > maxSaves[mainKey].Normal then
					currentRanking = false
				end
			end
			if #originalList == 0 then -- No new records
				table.insert(originalList, obj)
			end
			
			if isOverall then
				state.BestRank = currentRanking
			end
			
			return originalList
		end
		if bests.Overall then
			bests.Overall = setBests(bests.Overall, true)
		end
		if class == "Reactor" then
			-- Records are also split by laps
			bests[tostring(obj.Section)] = setBests(bests[tostring(obj.Section)])
		elseif mainKey == "Story" then
			-- Story missions are split by difficulty
			bests[obj.Difficulty] = setBests(bests[obj.Difficulty])
		else -- OSHA raids and the like have no split
			bests = setBests(bests)
		end
		return bests
	end, file)
	
	-- If the player survived, sort into speed records (ascending time, score as tiebreaker).
	if obj.Alive == true and obj.SpeedEligible and obj.TotalTime > 0 then
		DSHandler:UpdateTableValue(plr, mainKey.."SpeedRecords", topHierarchy, function(fastest)
			fastest = fastest or {}
			local function setFastest(originalList, isOverall)
				local currentRanking = 1
				
				for i, v in ipairs(originalList) do
					if v and v.Date == obj.Date and v.Player == obj.Player then
						-- Dupe prevention
						currentRanking = i
						if isOverall then
							state.FastestRank = currentRanking
						end
						return originalList
					end
				end
				for i, v in ipairs(originalList) do -- Add the score into its rightful place.
					-- Go first based on SCORE, then TIME as a tiebreaker.
					if v then -- not a brick
						if v["TotalTime"] > obj["TotalTime"] then -- DEFINITIVELY above
							table.insert(originalList, i, obj)
							currentRanking = i
							
							break
						elseif v.TotalTime == obj["TotalTime"] then -- POSSIBLY above
							if v.Score <= obj["Score"] then -- DEFINITELY above
								table.insert(originalList, i, obj)
								currentRanking = i
								
								break
							end
						end
					end
					if i == #originalList and i > 0 then -- Worst of them all
						currentRanking = i + 1
						table.insert(originalList, obj)
						break
					end
				end
				if #originalList > maxSaves[mainKey].Normal then
					repeat -- Remove outdated records until only 15 remain
						table.remove(originalList, #originalList)
					until #originalList <= maxSaves[mainKey].Normal
					if currentRanking > maxSaves[mainKey].Normal then
						currentRanking = false
					end
				end
				
				if #originalList == 0 then -- No new records
					table.insert(originalList, obj)
				end
				
				if isOverall then
					state.FastestRank = currentRanking
				end
				
				return originalList
			end
			
			if fastest.Overall then
				fastest.Overall = setFastest(fastest.Overall, true)
			end
			if class == "Reactor" then
				-- Records are also split by laps
				fastest[tostring(obj.Section)] = setFastest(fastest[tostring(obj.Section)])
			elseif mainKey == "Story" then
				-- Story missions are split by difficulty
				fastest[obj.Difficulty] = setFastest(fastest[obj.Difficulty])
			else -- OSHA raids and the like have no split
				fastest = setFastest(fastest, true)
			end
			
			return fastest
		end, file)
	end
	
	local wResult = DSHandler.SetWorldRecord(mainKey, class, topHierarchy, obj)
	if (wResult == nil or not wResult.Success) then
		if old then
			return nil -- Something went wrong
		else
			state.Success = false
		end
	else
		state.WorldRank = wResult.WorldRank
		state.WorldFastest = wResult.WorldFastest
	end
	
	-- And now recalculate the player's DFG.
	if not old then
		-- Not an old record, and the stats are needed
		local newDFG = module:CalcPlayerDFG(plr)
		state.New = newDFG
		state.Old = oldDFG
		state.Delta = newDFG - oldDFG
		state.Value = obj.DFG
		if state.RecentRank ~= nil and state.RecentRank > maxSaves[mainKey].DFGSum then
			state.DFGRankOut = true
		end
		if state.Success then
			-- Since record submitted successfully, not pending anymore
			DSHandler.UpdateValue(plr, "PendingRecords", function(existing)
				for i = #existing, 1, -1 do
					if existing[i].UniqueID == id then
						-- Remove this record from pending
						table.remove(existing, i)
					end
				end
				return existing
			end, file)
		end
	end
	
	return state
end

function module:CalcHypotheticalDFG(score, mName, shutdown)
	-- According to docs...
	local diff = nil
	if missions:GetDisasterInfo(mName) then -- Base game mission
		diff = missions:GetDisasterInfo(mName)
		if diff then
			if shutdown == true and missions:GetDisasterInfo(mName).EventType == "Reactor" then
				diff = diff["Difficulty"]["Shutdown"]
			else
				diff = diff["Difficulty"]["Base"]
			end
		end
	else -- Story mission / actual standalone
		diff = missions:GetInfo(mName) -- full data table
		if diff then
			diff = diff["Difficulty"]
		end
	end

	if diff == nil then -- Invalid!
		return nil
	end
	
	-- G = 5 * D * 2^(8(A - 0.875))
	return 5 * diff * 2^(8 * (score - 87500)/100000)
end

function module:CalcResultDFG(obj, mName, b, c)
	-- According to docs...
	local mInfo = nil
	local diff = nil
	if mName == nil then -- Auto-reassign
		if obj["Disaster"] then
			mName = obj["Disaster"]
		elseif obj["Mission"] then
			mName = obj["Mission"]
		end
	end
	if missions:GetDisasterInfo(mName) then -- Base game mission
		mInfo = missions:GetDisasterInfo(mName)
		if mInfo then
			if obj["Shutdown"] == true and missions:GetDisasterInfo(mName).EventType == "Reactor" then
				diff = mInfo["Difficulty"]["Shutdown"]
			else
				diff = mInfo["Difficulty"]["Base"]
			end
		end
	else -- Story mission / actual standalone
		if obj["Chapter"] and obj["Campaign"] then
			mInfo = missions:GetInfo(obj["Campaign"], obj["Chapter"], obj["Mission"]) -- Use in-result data
		else
			mInfo = missions:GetInfo(mName, b, c) -- full data table
		end
		
		if mInfo then
			diff = mInfo["Difficulty"][obj["Difficulty"]]
		end
	end
	
	if mInfo == nil or obj.Stats == nil then -- Invalid!
		return 0
	end
	
	-- Calculate True Score
	local timeMax = 1
	local tScore = obj.Score
	local bonuses = {}
	if obj.Accuracy > values.TimeUncapStart then
		timeMax += (obj.Accuracy - values.TimeUncapStart) * values.TUFactor * 100
		if obj.Accuracy == 1 then
			timeMax = math.huge -- Uncap at 100% acc!
		end
		for i in ipairs(obj.Stats) do
			-- Every criterion can earn a bonus for beating its best bracket (Raw > Recorded),
			-- though in practice only Time-like criteria can actually exceed "perfect".
			local breakdown = obj.Breakdown and obj.Breakdown[i]
			if breakdown then
				for name, entry in pairs(breakdown) do
					if entry.Raw > entry.Recorded then -- Score bonus!
						entry.True = math.min(entry.Raw, entry.Recorded * timeMax) -- Same cap ScorerBase uses, with the current values
						tScore += entry.True - entry.Recorded
					end
				end
			end
		end
	end
	
	-- G = 5 * D * 2^(8(A - 0.875))
	return 5 * (diff or 0) * 2^(8 * ((tScore or 0) - 87500)/100000), bonuses
end

function module:CalcPlayerRank(plr)
	-- Get the highest DFG out of all the player's files...
	local data = DSHandler:GetDirectData(plr)
	if not data then
		return nil
	end
	data = data.SaveData
	
	local highest = 0
	for num, val in pairs(data) do
		if val.DFGPoints > highest then
			highest = val.DFGPoints
		end
	end
	
	-- Set DFG rank
	ranks:SetAsync(plr.Name, math.round(highest * 1000))
	local pages = ranks:GetSortedAsync(false, 50)
	local index = 1
	local finished = false

	while true do -- Find rank
		local page = pages:GetCurrentPage()
		for _, entry in ipairs(pages:GetCurrentPage()) do
			if entry.key == plr.Name then -- Found our rank!
				finished = true
				break
			end
			index += 1
		end
		if pages.IsFinished or finished then
			break
		end
		pages:AdvanceToNextPageAsync()
	end

	for num, val in pairs(data) do
		DSHandler.SetValue(plr, "DFGRank", index, num)
	end
end

function module:CalcPlayerDFG(plr, file)
	-- First, reverify everything...
	module.Recalculate(plr, file)
	
	-- Hahaha, grass? Never heard of it! (what a line)
	local sum = 0
	local mScore = 0 -- M-Score: Best records for every mission, + 20 most recents.
	local dScore = 0 -- D-Score: Best records for every event (both variants?), + 15 most recents.
	local bScore = 0
	
	local keyList = {
		"Story",
		"Disaster"
	}
	
	local function findBest(list) -- Find the best record of a list
		for i, record in ipairs(list) do -- Inside the list, searching for best ranked
			if record.Ranked and record.DFG then
				return record.DFG
			end
		end
		return 0
	end
	
	-- D-Score Bests
	local dBests = DSHandler:GetValue(plr, "DisasterRecords", file)
	-- Get the best from every variant
	if dBests then
		for dName, variants in pairs(dBests) do
			for category, list in pairs(variants) do
				if list.Overall then -- Only check overall
					for i = 1, #list.Overall do -- Inside the variant, searching for best ranked
						if list.Overall[i].Ranked and list.Overall[i].DFG then
							dScore += list.Overall[i].DFG
							break -- Found our first one!
						end
					end
				else -- All records are overall
					for i = 1, #list do -- Inside the variant, searching for best ranked
						if list[i].Ranked and list[i].DFG then
							dScore += list[i].DFG
							break -- Found our first one!
						end
					end
				end
			end
		end
	end
	-- M-Score Bests
	local mBests = DSHandler:GetValue(plr, "StoryRecords", file)
	if mBests then
		for cCode, info in pairs(campaigns) do
			if info.Chapters then -- Iterate through all chapters
				for i, chapInfo in ipairs(info.Chapters) do
					if chapInfo.Name == nil or mBests[cCode][chapInfo.Name] == nil then
						-- Chapter does not yet exist
						continue
					end

					for mName, rList in pairs(mBests[cCode][chapInfo.Name]) do -- Iterate directly through missions
						mScore += findBest(rList.Overall or {})
					end
				end
			else
				for mName, rList in pairs(mBests[cCode]) do -- Iterate directly through missions
					mScore += findBest(rList.Overall or {})
				end
			end
		end
	end
	
	-- D-Score, M-Score Recents
	for _, key in ipairs(keyList) do
		local bests = deepClone(DSHandler:GetTableValue(plr, key.."RecentRecords", "DFGOverall", file))
		if not bests then continue end
		
		table.sort(bests, function(a, b)
			return a.DFG > b.DFG
		end)
		local count = 0
		for i = 1, #bests do -- Iterate through the now sorted list
			if bests[i].Ranked then -- Count this as a record
				count += 1
				if key == "Story" then
					mScore += bests[i].DFG
				else
					dScore += bests[i].DFG
				end
			end
			if count >= maxSaves[key].DFGSum then
				break -- Max amount of records accounted for
			end
		end
	end
	
	-- B-Score: Add up all badge scores.
	bScore = badges:GetBadgeDFG(plr, file)
	sum = dScore + mScore + bScore
	
	DSHandler.SetValue(plr, "DFGPoints", sum, file)
	DSHandler.SetValue(plr, "DFGBreakdown", {
		Mission = mScore,
		Disaster = dScore,
		Badge = bScore
	}, file)
	
	return sum
end

function onUpdate(plr, key)
	if key ~= nil and key ~= "CurrentFile" and key ~= "SaveFiles" and key ~= "DeletedFiles" then
		return nil -- No change
	end
	
	local files = DSHandler:GetFiles(plr)
	for _, file in ipairs(files) do -- update every file's DFG
		module:CalcPlayerDFG(plr, file)
		module.SlowReassign(plr, file)
		module:CalcPlayerRank(plr)
	end
end

rStorage:WaitForChild("Events"):WaitForChild("Datastore"):WaitForChild("OnUpdate").Event:Connect(onUpdate)

-- Resubmitting lost records
function playerAdded(plr)
	local files = DSHandler:GetFiles(plr)
	for _, file in ipairs(files) do
		local pending = DSHandler:GetValue(plr, "PendingRecords", file)
		if not pending or #pending == 0 then continue end
		
		local done = {}
		for i = #pending, 1, -1 do
			local entry = pending[i]
			local res = module.SubmitScore(plr, entry.Object, entry.MissionName, file, true)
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
		end, file)
	end
	local deleted = DSHandler:GetDeletedFiles(plr)
	for _, file in ipairs(deleted) do
		local pending = DSHandler:GetValue(plr, "PendingRecords", file)
		if not pending or #pending == 0 then continue end

		local done = {}
		for i = #pending, 1, -1 do
			local entry = pending[i]
			local res = module.SubmitScore(plr, entry.Object, entry.MissionName, file, true)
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
		end, file)
	end
end
Players.PlayerAdded:Connect(playerAdded)

return module