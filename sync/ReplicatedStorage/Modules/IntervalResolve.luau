local module = {}

function module.GetTime(list, ignoreEnds)
	local gst = game.Workspace:GetServerTimeNow()
	local sum = 0
	for i, interval in ipairs(list) do
		sum += (interval[2] and interval[2] - interval[1])
			or (ignoreEnds ~= true and gst - interval[1])
			or 0
	end
	return sum
end

return module