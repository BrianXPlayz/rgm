local module = {}

module.BaseValues = {
	PipeLeak = {
		Power = 0.04,
		RP = 0.025,
		Heal = 1,
	},
	Vent = {
		Power = 0.02,
		RP = 0.015,
		Heal = 0.5,
	},
	CeilingPlank = {
		Power = 0.08,
		RP = 0.035,
		Heal = 2.5,
	},
	Terminal = {
		Power = 0.08,
		RP = 0.035,
		Heal = 2.5,
	},

	-- Capstones
	Capstone = {
		Power = 0.05,
		RP = 0.035,
		Heal = 2,
	}
}
module.EnemyValues = {
	Generic = {
		Power = 0.02,
		RP = 0.01,
		Heal = 0.5
	},
	Rusher = {
		Power = 0.03,
		RP = 0.02,
		Heal = 1
	},
	Tank = {
		Power = 0.04,
		RP = 0.04,
		Heal = 2
	},
	Sniper = {
		Power = 0.03,
		RP = 0.025,
		Heal = 2
	},
	Sapper = {
		Power = 0.075,
		RP = 0.05,
		Heal = 5
	},
}

function module.format_int(number, places) -- credit to Bart Kiers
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

function module.formatTime(val)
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

function module.skibidiShuffle(original)
	local copy = table.clone(original)
	local ret = {}
	for i = 1, #original do
		local index = math.random(1, #copy)
		table.insert(ret, copy[index])
		table.remove(copy, index)
	end
	return ret
end

function module.MovementMode(plr, bool)
	if not game:GetService("RunService"):IsServer() then
		return
	end
	
	plr.DevComputerMovementMode = bool and Enum.DevComputerMovementMode.UserChoice or Enum.DevComputerMovementMode.Scriptable
	plr.DevTouchMovementMode = bool and Enum.DevTouchMovementMode.UserChoice or Enum.DevTouchMovementMode.Scriptable
end

function module.ShouldShowTutorial(lastTime, license)
	-- Licensed Rank determines interval.
	local diff = DateTime.now().UnixTimestamp - lastTime
	if license == 0 then
		return true
	end
	
	return ((diff / 60 / 60 / 24) > license)
end

return module