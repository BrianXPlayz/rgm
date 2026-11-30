local module = {}

function module.GetTime(list)
	local gst = game.Workspace:GetServerTimeNow()
	local sum = 0
	for i, interval in ipairs(list) do
		sum += (interval[2] and interval[2] - interval[1]) or gst - interval[1]
	end
	return sum
end

return module