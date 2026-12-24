local plr = script.Parent.Parent.Parent
local rStorage = game:GetService("ReplicatedStorage")
local DSHandler = require(rStorage:WaitForChild("DataStoreHandler"))

function onSync(p, char, state)
	if p ~= plr then
		return nil
	end
	
	if char:WaitForChild("CharacterState").Value == "Ultimate" then
		return nil
	end
	
	if state == false then
		repeat
			char.CharacterHandler:WaitForChild("StateManager").SetLastIdle:Fire("Busy")
			char.CharacterHandler:WaitForChild("StateManager").SetState:Fire("Busy")
			task.wait()
		until char.CharacterState.Value == "Busy"
	else
		repeat
			char.CharacterHandler:WaitForChild("StateManager").SetLastIdle:Fire("Idle")
			char.CharacterHandler:WaitForChild("StateManager").SetState:Fire("Idle")
			task.wait()
		until char.CharacterState.Value == "Idle"
	end
end
script.SetBusy.OnServerEvent:Connect(onSync)

function onLock(p, state)
	if p ~= plr then
		return nil
	end

end
script.SetMLock.OnServerEvent:Connect(onLock)

function getBinds(p)
	return DSHandler:GetValue(p, "Keybinds")
end
script.GetBinds.OnServerInvoke = getBinds
function getSet(p)
	return DSHandler:GetValue(p, "Settings")
end
script.GetSettings.OnServerInvoke = getSet