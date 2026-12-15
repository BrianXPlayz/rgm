-- Services
const rStorage = game:GetService("ReplicatedStorage")
const DataEvent = rStorage.Events.Datastore.OnUpdate

-- Modules
local DSHandler = require(rStorage.DataStoreHandler)

-- Objects/storage
local plr = script.Parent.Parent.Parent
local records = {}

function onUpdate(p)
	if p ~= plr then
		return -- Wrong player
	end
	
	records = DSHandler:GetValue(plr, "Records")
	script.Parent.TitleManager.RecordUpdate:FireClient(plr, records)
end
DataEvent.Event:Connect(onUpdate)
onUpdate(plr)