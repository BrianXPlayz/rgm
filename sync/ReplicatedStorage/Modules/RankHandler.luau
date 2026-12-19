local module = {}

-- Services
const rStorage = game:GetService("ReplicatedStorage")
const uiBank = rStorage.UIDatabase
const rService = game:GetService("RunService")
const uService = game:GetService("UserService")
const Players = game:GetService("Players")

-- Values
const modes = require(rStorage.Modules.Databases.ModeInfo):GetModes()
const isServer = rService:IsServer()
local userCache = {}
local ranks = {
	["how"] = {Symbol = "??", Threshold = -math.huge, Order = 0},
	["SUPER FIRED!!!!!!!!!"] = {Symbol = "-", Threshold = 0, Order = 1},
	["FIRED!!!!!!"] = {Symbol = "F-", Threshold = 0.01, Order = 2},
	["F"] = {Threshold = 1, Order = 3},
	["F+"] = {Threshold = 2, Order = 4},
	["D"] = {Threshold = 3, Order = 5},
	["D+"] = {Threshold = 4, Order = 6},
	["C"] = {Threshold = 5, Order = 7},
	["C+"] = {Threshold = 6, Order = 8},
	["B"] = {Threshold = 7, Order = 9},
	["B+"] = {Threshold = 8, Order = 10},
	["A"] = {Threshold = 9, Order = 11},
	["A+"] = {Threshold = 10, Order = 12},
	["High A"] = {Symbol = "A^", Threshold = 11, Order = 13},
	["Peak A"] = {Symbol = "A*", Threshold = 12, Order = 14},
	["S"] = {Threshold = 13, Order = 15},
	["S+"] = {Threshold = 14, Order = 16},
	["High S"] = {Symbol = "S^", Threshold = 15, Order = 17},
	["Peak S"] = {Symbol = "S*", Threshold = 16, Order = 18},
	["SS"] = {Threshold = 17, Order = 19},
	["Professional"] = {Symbol = "P", Threshold = 18, Order = 20},
	["Professional+"] = {Symbol = "P+", Threshold = 19, Order = 21},
	["High Professional"] = {Symbol = "P^", Threshold = 20, Order = 22},
	["Peak Professional"] = {Symbol = "P*", Threshold = 21, Order = 23},
	["Expert"] = {Symbol = "X", Threshold = 22, Order = 24},
	["Expert+"] = {Symbol = "X+", Threshold = 23, Order = 25},
	["High Expert"] = {Symbol = "X^", Threshold = 24, Order = 26},
	["Peak Expert"] = {Symbol = "X*", Threshold = 25, Order = 27},
	["Candidate Master"] = {Symbol = "CM", Threshold = 26, Order = 28},
	-- Roll grades
	["Master"] = {Symbol = "M", Threshold = 27, Order = 29},
	["Master+"] = {Symbol = "M+", Threshold = 28, Order = 30},
	["High Master"] = {Symbol = "M^", Threshold = 29, Order = 31},
	["Peak Master"] = {Symbol = "M*", Threshold = 30, Order = 32},
	["International Master"] = {Symbol = "IM", Threshold = 31, Order = 33},
	["International Master+"] = {Symbol = "IM+", Threshold = 32, Order = 34, Survival = true},
	["Grandmaster"] = {Symbol = "GM", Threshold = 32, Order = 35, Survival = true, License = 32},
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
function format_int(number, places) -- credit to Bart Kiers
	if type(places) == "number" then
		number = math.floor(number * 10^places)/10^places
		local cutoffs = places
		for i = 0, places do
			if number == math.floor(number * 10^i)/10^i then -- round check
				cutoffs = places - i
				break
			end
		end

		number = tostring(number)
		if cutoffs == places and places > 0 then -- add decimal
			number = number.."."
		end

		-- Now add zeroes
		for i = 1, cutoffs do
			number = number.."0"
		end
	end

	local i, j, minus, int, fraction = tostring(number):find('([-]?)(%d+)([.]?%d*)')
	-- reverse the int-string and append a comma to all blocks of 3 digits
	int = int:reverse():gsub("(%d%d%d)", "%1,")
	-- reverse the int-string back remove an optional comma and put the 
	-- optional minus and fractional part back
	return minus .. int:reverse():gsub("^,", "") .. fraction
end
function formatTime(val)
	local mins = math.floor(val/60)
	local secs = math.fmod(math.floor(val), 60)
	local msec = math.fmod(math.floor(val * 1000), 1000)
	local mString = tostring(msec)

	if secs < 10 then
		secs = "0"..tostring(secs)
	end
	for i = 1, 2 do
		if msec < 10^i then
			mString = "0"..mString
		end
	end
	return tostring(mins)..":"..tostring(secs).."."..mString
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
					formatTime(actualTable[i]) or 0
				)
			else
				if type(actualTable[i]) == "number" then
					actualTable[i] = format_int(actualTable[i], 2)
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

return module