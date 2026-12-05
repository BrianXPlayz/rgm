local deathMessageEvent = game.ReplicatedStorage.Events.PlayerDied

function Fire(Message)
	deathMessageEvent:FireAllClients(Message)
end

deathMessageEvent.OnServerEvent:Connect(function(message)
	Fire(message)
end)