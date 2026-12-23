local module = {}

-- Services
const rStorage = game:GetService("ReplicatedStorage")
const uiBank = rStorage.UIDatabase
const rService = game:GetService("RunService")
const uService = game:GetService("UserService")
const Players = game:GetService("Players")
const util = require(rStorage.Modules.Utility)

-- Values
const modes = require(rStorage.Modules.Databases.ModeInfo):GetModes()
const isServer = rService:IsServer()
local userCache = {}
local ranks = {
	["how"] = {Symbol = "??", Threshold = -math.huge, Order = 1},
	["SUPER FIRED!!!!!!!!!"] = {Symbol = "-", Threshold = 0, Order = 2},
	["FIRED!!!!!!"] = {Symbol = "F-", Threshold = 0.01, Order = 3},
	["F"] = {Threshold = 1, Order = 4},
	["F+"] = {Threshold = 2, Order = 5},
	["D"] = {Threshold = 3, Order = 6},
	["D+"] = {Threshold = 4, Order = 7},
	["C"] = {Threshold = 5, Order = 8},
	["C+"] = {Threshold = 6, Order = 9},
	["B"] = {Threshold = 7, Order = 10},
	["B+"] = {Threshold = 8, Order = 11},
	["A"] = {Threshold = 9, Order = 12},
	["A+"] = {Threshold = 10, Order = 13},
	["High A"] = {Symbol = "A^", Threshold = 11, Order = 14},
	["Peak A"] = {Symbol = "A*", Threshold = 12, Order = 15},
	["S"] = {Threshold = 13, Order = 16},
	["S+"] = {Threshold = 14, Order = 17},
	["High S"] = {Symbol = "S^", Threshold = 15, Order = 18},
	["Peak S"] = {Symbol = "S*", Threshold = 16, Order = 19},
	["SS"] = {Threshold = 17, Order = 20},
	["Professional"] = {Symbol = "P", Threshold = 18, Order = 21},
	["Professional+"] = {Symbol = "P+", Threshold = 19, Order = 22},
	["High Professional"] = {Symbol = "P^", Threshold = 20, Order = 23},
	["Peak Professional"] = {Symbol = "P*", Threshold = 21, Order = 24},
	["Expert"] = {Symbol = "X", Threshold = 22, Order = 25},
	["Expert+"] = {Symbol = "X+", Threshold = 23, Order = 26},
	["High Expert"] = {Symbol = "X^", Threshold = 24, Order = 27},
	["Peak Expert"] = {Symbol = "X*", Threshold = 25, Order = 28},
	["Candidate Master"] = {Symbol = "CM", Threshold = 26, Order = 29},
	-- Roll grades
	["Master"] = {Symbol = "M", Threshold = 27, Order = 30},
	["Master+"] = {Symbol = "M+", Threshold = 28, Order = 31},
	["High Master"] = {Symbol = "M^", Threshold = 29, Order = 32},
	["Peak Master"] = {Symbol = "M*", Threshold = 30, Order = 33},
	["International Master"] = {Symbol = "IM", Threshold = 31, Order = 34},
	["International Master+"] = {Symbol = "IM+", Threshold = 32, Order = 35, Survival = true},
	["Grandmaster"] = {Symbol = "GM", Threshold = 32, Order = 36, Survival = true, License = 32},
}
local propFormats = {
	RankPoints = "%* RP",
	Power = "%*<font size='40'>GW</font>",
	TotalTime = "IN %*",
	Rank = "%*",
}
local orderedRanks = {}
for i, v in pairs(ranks) do
	orderedRanks[v.Order] = {
		Name = i,
	}
	for property, value in pairs(v) do
		if property == "Order" then
			continue -- Already set
		end
		orderedRanks[v.Order][property] = value
	end
end

-- Helpers
function deepClone(v)
	if type(v) ~= "table" then return v end
	
	local nTab = {}
	for i, val in pairs(v) do
		if type(val) == "table" then
			nTab[i] = deepClone(val)
		else
			nTab[i] = val
		end
	end
	return nTab
end

function module:GetRanks(key)
	return key and ranks[key] or ranks
end

function module:GetOrderedRanks(order)
	return order and orderedRanks[math.floor(order)] or orderedRanks
end

function module:Cache(info)
	if type(info) ~= "table" then
		return
	end
	
	local targets = {}
	for i, v in ipairs(info) do
		if typeof(v) == "table" and v.Player then -- Table of records
			if userCache[v.Player] == nil then
				table.insert(targets, v.Player)
			end
		elseif type(v) == "number" then -- Table of IDs
			if userCache[v] == nil then
				table.insert(targets, v)
			end
		end
	end
	
	-- Cache
	local infos = uService:GetUserInfosByUserIdsAsync(targets)
	for i, v in pairs(infos) do
		userCache[v.Id] = v
	end
end

function module:GenerateRecord(info, placement)
	if type(placement) ~= "number" then
		placement = 0
	end
	
	local clone = uiBank.RecordTemplate:Clone()
	clone.Placement.Text = "#"..tostring(placement)
	
	-- MANUALLY set the username and snapshot of the player.
	clone.Snapshot.Image = Players:GetUserThumbnailAsync(info.Player, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size180x180)
	if not userCache[info.Player] then
		module:Cache({info.Player}) -- just to be safe
	end

	if userCache[info.Player] then
		clone.Holder.Text = userCache[info.Player].DisplayName
	else
		clone.Holder.Text = "User ID "..tostring(info.Player)
	end

	-- actually do stuff now
	local actualTable = deepClone(info)
	actualTable.Rank = ranks[info.Rank] and ranks[info.Rank].Symbol or info.Rank
	if not ranks[info.Rank] then
		warn("Unknown rank: "..tostring(info.Rank))
	end
	for i, v in pairs(propFormats) do
		if actualTable[i] then
			-- not the best way to handle this
			if i == "TotalTime" then
				clone[i].Text = string.format(v,
					util.formatTime(actualTable[i]) or 0
				)
			else
				if type(actualTable[i]) == "number" then
					actualTable[i] = util.format_int(actualTable[i], 2)
				end
				clone[i].Text = string.format(v,
					actualTable[i] or 0
				)
			end
		end
	end
	
	-- green or orange line
	if modes[info.Gamemode].RushGoal and info.Power >= modes[info.Gamemode].RushGoal then
		clone.Power.TextColor3 = Color3.new(1, 1, 0)
		clone.TotalTime.TextColor3 = Color3.new(1, 1, 0)
	end
	if info.Power >= modes[info.Gamemode].TrueGoal then
		clone.Power.TextColor3 = Color3.new(0, 1, 0.5)
		clone.TotalTime.TextColor3 = Color3.new(0, 1, 0.5)
	end
	
	clone.LayoutOrder = placement
	
	return clone
end

function module:GetRankList(mode)
	local modeInfo = modes[mode]
	if modeInfo == nil then return {} end
	
	local fullList = deepClone(modeInfo.Ranks)
	
	if type(fullList) ~= "table" or #fullList <= 0 then
		-- Fill in default ranks
		fullList = {}
		for i, v in pairs(ranks) do
			fullList[v.Order] = {
				Name = i,
			}
			for property, value in pairs(v) do
				if property == "Order" then
					continue -- Already set
				end
				fullList[v.Order][property] = value
			end
		end
	else
		-- Fill in default values
		for i, v in pairs(fullList) do
			if v.Threshold == nil then
				v.Threshold = ranks[v.Name].Threshold
			end
		end
	end

	-- Rank cap
	if modeInfo.RankCap then
		for i, v in pairs(fullList) do
			if v.Threshold > modeInfo.RankCap then
				fullList[i] = nil
			end
		end
	end
	
	return fullList
end

return module