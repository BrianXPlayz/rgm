local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local REFRESH_INTERVAL = 20
local MAX_LEADERBOARD_ITEMS = 8
local DSLB = DataStoreService:GetOrderedDataStore("DonoPurchaseLB_V1") 
local productsModule = require(script.Products)
local products = productsModule.Products

local function numberConvert(num)
	local suffixes = {"", "k", "M", "B", "T", "qd", "Qn", "sx", "Sp", "O", "N", "de", "Ud", "DD", "tdD", "qdD", "QnD", "sxD", "SpD", "OcD", "NvD", "Vgn", "UVg", "DVg", "TVg", "qtV", "QnV", "SeV", "SPG", "OVG", "NVG"}
	local n = tonumber(num)
	if not n then return tostring(num) end
	if n < 1000 then return tostring(n) end
	if n < 1000000 then
		local formatted = tostring(n)
		while true do
			local replaced
			formatted, replaced = string.gsub(formatted, "^(-?%d+)(%d%d%d)", "%1,%2")
			if replaced == 0 then break end
		end
		return formatted
	else
		local i = math.floor(math.log10(n) / 3)
		local suffix = suffixes[i + 1]
		if suffix then
			local short = n / (10 ^ (i * 3))
			return string.format("%.1f%s", short, suffix)
		end
		return tostring(n)
	end
end

local activeFrames = {}

local function ensureListLayoutOrder(leaderboardFrame)
	local layout = leaderboardFrame:FindFirstChildOfClass("UIListLayout")
	if layout then
		layout.SortOrder = Enum.SortOrder.LayoutOrder
	end
end

local function updateScrollingFrame()
	local leaderboardFrame = script.Parent.Frame.Leaderboard
	ensureListLayoutOrder(leaderboardFrame)

	local ok, pages = pcall(function()
		return DSLB:GetSortedAsync(false, MAX_LEADERBOARD_ITEMS)
	end)
	if not ok or not pages then 
		warn("Failed to fetch leaderboard data from DataStore")
		return 
	end
	local sorted = pages:GetCurrentPage()
	local seenThisRefresh = {}
	for rank, entry in ipairs(sorted) do
		local amount = entry.value
		if amount > 0 then
			local userId = tonumber(entry.key)
			if not userId then continue end
			seenThisRefresh[userId] = true
			local color
			if rank == 1 then
				color = Color3.fromRGB(162, 147, 57)
			elseif rank == 2 then
				color = Color3.fromRGB(128, 128, 128)
			elseif rank == 3 then
				color = Color3.fromRGB(112, 71, 45)
			else
				color = Color3.fromRGB(26, 26, 26)
			end
			local frame = activeFrames[userId]
			if frame then
				frame.Robux.Text = numberConvert(amount) .. " R$"
				frame.BackgroundColor3 = color
				frame.LayoutOrder = rank
			else
				local userName = "Unknown"
				pcall(function()
					userName = Players:GetNameFromUserIdAsync(userId)
				end)
				local thumbnail = ""
				pcall(function()
					thumbnail = Players:GetUserThumbnailAsync(userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size420x420)
				end)
				local newFrame = script.DonatorTemplate:Clone()
				newFrame.ImageLabel.Image = thumbnail
				newFrame.DonatorName.Text = userName
				newFrame.Robux.Text = numberConvert(amount) .. " R$"
				newFrame.BackgroundColor3 = color
				newFrame.LayoutOrder = rank
				newFrame.Parent = leaderboardFrame
				activeFrames[userId] = newFrame
			end
		end
	end
	for userId, frame in pairs(activeFrames) do
		if not seenThisRefresh[userId] then
			frame:Destroy()
			activeFrames[userId] = nil
		end
	end
end

MarketplaceService.ProcessReceipt = function(receiptInfo)
	local userId = receiptInfo.PlayerId
	local spent = tonumber(receiptInfo.CurrencySpent) or 0
	local success = pcall(function()
		DSLB:IncrementAsync(tostring(userId), spent)
	end)
	if success then
		task.spawn(updateScrollingFrame)
		return Enum.ProductPurchaseDecision.PurchaseGranted
	else
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
end

script.UpdatePlayerDonoStats.OnServerEvent:Connect(function(plr, product)
	local productId = tonumber(product)
	if productId then
		MarketplaceService:PromptProductPurchase(plr, productId)
	end
end)

task.spawn(function()
	while true do
		updateScrollingFrame()
		task.wait(REFRESH_INTERVAL)
	end
end)