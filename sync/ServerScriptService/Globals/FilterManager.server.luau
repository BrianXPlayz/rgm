local TextService = game:GetService("TextService")

local function filterText(text, player)
	local success, result = pcall(function()
		return TextService:FilterStringAsync(
			text,
			player,
			Enum.TextFilterContext.PublicChat
		)
	end)

	if not success then
		warn("Filter failed:", result)
		return nil
	end

	local success2, filtered = pcall(function()
		return result:GetNonChatStringForBroadcastAsync()
	end)

	if not success2 then
		warn("Broadcast filter failed")
		return nil
	end

	return filtered
end

game.ReplicatedStorage.Events.GetFiltered.OnServerInvoke = function(player, text)
	if typeof(text) ~= "string" then
		return ""
	end

	if #text > 200 then
		text = text:sub(1, 200)
	end

	return filterText(text, player) or ""
end