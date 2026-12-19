local dataEvents = game:GetService("ReplicatedStorage"):WaitForChild("Events"):WaitForChild("Datastore")
local DSHandler = require(game:GetService("ReplicatedStorage").DataStoreHandler)
local plr = nil

function setPlayer(player)
	plr = player
end

script.Parent.UpdateBinds.OnServerEvent:Connect(setPlayer)
repeat
	wait()
until plr ~= nil -- Wait for player to be set

function update()
	local init = DSHandler:GetValue(plr, "Keybinds")
	if init ~= nil then
		script.Parent.UpdateBinds:FireClient(plr, init)
	end
end

dataEvents.OnUpdate.Event:Connect(update)

update()