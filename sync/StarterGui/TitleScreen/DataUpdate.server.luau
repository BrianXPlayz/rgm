-- Services
const rStorage = game:GetService("ReplicatedStorage")
const DataEvent = rStorage.Events.Datastore.OnUpdate

-- Modules
local DSHandler = require(rStorage.DataStoreHandler)
local Ranks = require(rStorage.Modules.RankHandler)
local rList = Ranks:GetRanks()

-- Objects/storage
local plr = script.Parent.Parent.Parent
local records = {}
local lr = 0

function onUpdate(p)
	if p ~= plr then
		return -- Wrong player
	end
	
	records = DSHandler:GetValue(plr, "Records")
	script.Parent.TitleManager.RecordUpdate:FireClient(plr, records)
	
	lr = DSHandler:GetValue(plr, "LicensedRank")
end
DataEvent.Event:Connect(onUpdate)
onUpdate(plr)