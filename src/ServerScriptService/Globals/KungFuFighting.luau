local module = {}

--[[
Anticheat system.
Activates when a player has made a bad decision.

Vocals: Stelle
Instrumental: Stelle
Original: Carl Douglas
Ears: Destroyed
RobloxBetaPlayer Instance: Crashed
Hotel: Trivago
]]
local penalties = {
	
}

function module.Activate(plr, violation)
	
	-- if the player tries to delete the cutscene, we know.
end

function module.GameHasDied(script_path,errors)
	
	task.wait(25)
	
	for _,a in game.Players:GetPlayers() do
		a:Kick("Unfortunately, a vital part of the game's code decided to die. Please report this in the Discord. Error: "..script_path.." "..errors)
	end
	--kinda wip rn lo
end

function module.Ban(plr)
	plr:Kick("TRICKED ME, DIDN'T YOU??!!")
end

function module.TrackVitalStuff()
	
	local function serverShutdown()
		local scorer = require(game:GetService("ServerScriptService").PerformanceTrackers.Scorer)
		print("DANGER! A vital script has been deleted! This game will now be forced to restart!")
		scorer:End(nil, false, true, false)
	end

	local targets = {"ServerScriptService","ReplicatedStorage","ServerStorage"}

	for _,serviceName in ipairs(targets) do
		local service = game:GetService(serviceName)
		service.DescendantRemoving:Connect(function(descendant)
			if descendant:IsA("LuaSourceContainer") or descendant:IsA("ValueBase") or descendant:IsA("RemoteEvent")  or descendant:IsA("RemoteFunction") or descendant:IsA("BindableEvent") or descendant:IsA("BindableFunction") then
				print("ALERTA! Someone has deleted a vital piece of the game's code! What was deleted: "..descendant.Name.." ["..descendant.ClassName.."]")
				task.spawn(serverShutdown)
			end
		end)
	end
	
	script.Destroying:Connect(function()
		task.spawn(serverShutdown)
	end)
	
end

game:GetService("ReplicatedStorage").Events.DebugMode.OnServerEvent:Connect(function(plr)
	module.Ban(plr)
end)

game.ReplicatedStorage.Events.IServer.OnServerInvoke = function(player: Player, instanceName: string, parent: Instance)
	if not instanceName or not parent then
		module.Ban(player)
	end
	
	return parent:FindFirstChild(instanceName) ~= nil
end

--[[game:GetService("ReplicatedStorage").Events.GameHasDiedSignal.Event:Connect(function(script_path,err)
	if game:GetService("RunService"):IsStudio() then
		print("You're in studio goofball! Any and all errors associated with the game's vital scripts will be ignored!")
	else
	module.GameHasDied(script_path,err)
	end
end)]] -- temporarily disabled

return module