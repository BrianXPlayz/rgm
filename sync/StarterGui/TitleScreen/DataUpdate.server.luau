-- Services
const rStorage = game:GetService("ReplicatedStorage")
const DataEvent = rStorage.Events.Datastore.OnUpdate

-- Modules
local DSHandler = require(rStorage.DataStoreHandler)
local Modes = require(rStorage.Modules.Databases.ModeInfo):GetModes()
local Ranks = require(rStorage.Modules.RankHandler):GetOrderedRanks()
local UnorderedRanks = require(rStorage.Modules.RankHandler):GetRanks()
local util = require(rStorage.Modules.Utility)

-- Objects/storage
local plr = script.Parent.Parent.Parent
local records = {}
local lr = 0 -- Capped LR
local ulr = 0 -- Uncapped LR

local license = script.Parent:WaitForChild("MainMenu"):WaitForChild("Content"):WaitForChild("License")

-- Initiate modes
for ID, modeInfo in pairs(Modes) do
	if modeInfo.Unlisted then continue end
	if modeInfo.License <= 0 then
		continue
	end
	
	local clone = script.LicenseModeTemp:Clone()
	clone.Name = ID
	clone.Gamemode.Text = modeInfo.Shortened
	clone.LayoutOrder = modeInfo.Order
	clone.Parent = license.Modes
end

function onUpdate(p, k)
	if p ~= plr then
		return -- Wrong player
	end
	if k ~= nil and k ~= "Records" and k ~= "LicensedRank" and k ~= "UncappedLicensedRank" then
		return -- Not the correct key
	end
	
	records = DSHandler:GetValue(plr, "Records")
	script.Parent.TitleManager.RecordUpdate:FireClient(plr, records)
	
	lr = DSHandler:GetValue(plr, "LicensedRank")
	ulr = DSHandler:GetValue(plr, "UncappedLicensedRank")
	
	for ID, list in pairs(records) do
		if license.Modes:FindFirstChild(ID) == nil then
			continue
		end
		if #list <= 0 or not list[1].Rank then -- No rank
			license.Modes[ID].Value.Text = "-"
			continue
		end
		if Modes[ID].License <= 0 then
			continue
		end
		
		license.Modes[ID].Value.Text = UnorderedRanks[list[1].Rank] and UnorderedRanks[list[1].Rank].Symbol or list[1].Rank
	end
	
	local actualOrder = Ranks[#Ranks]
	for key, info in ipairs(Ranks) do
		if info.Threshold > lr then
			actualOrder = Ranks[key - 1]
			break
		end
	end
	if actualOrder then
		license.Rank.Text = actualOrder.Symbol or actualOrder.Name
	else
		license.Rank.Text = "-"
	end
end
DataEvent.Event:Connect(onUpdate)
onUpdate(plr)

function showTut(plr)
	return util.ShouldShowTutorial(
		DSHandler:GetValue(plr, "LastLogin"),
		DSHandler:GetValue(plr, "LicensedRank")
	)
end

script.ShowTutorial.OnServerInvoke = showTut