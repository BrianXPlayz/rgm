local module = {}

local ranks = {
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
	["Master"] = {Symbol = "M", Threshold = 27, Order = 29},
	["Master+"] = {Symbol = "M+", Threshold = 28, Order = 30},
	["High Master"] = {Symbol = "M^", Threshold = 29, Order = 31},
	["Peak Master"] = {Symbol = "M*", Threshold = 30, Order = 32},
	["International Master"] = {Symbol = "IM", Threshold = 31, Order = 33},
	["International Master+"] = {Symbol = "IM+", Threshold = 32, Order = 34, Survival = true},
	["Grandmaster"] = {Symbol = "GM", Threshold = 32, Order = 35, Survival = true, License = 33},
}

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

return module