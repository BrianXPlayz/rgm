--[[ # FullGiveAll by ZV800 / z3ck200 ]]


return function(Vargs)
	local server = Vargs.Server
	local service = Vargs.Service
	local Settings = server.Settings
	local Functions, Commands, Admin, Anti, Core, HTTP, Logs, Remote, Process, Variables, Deps =
		server.Functions, server.Commands, server.Admin, server.Anti, server.Core, server.HTTP, server.Logs, server.Remote, server.Process, server.Variables, server.Deps
	local TeleportService: TeleportService = service.TeleportService
	local Players: Players = service.Players
	local server, service = Vargs.Server, Vargs.Service


	server.Commands.FullGiveAll = {
		Prefix = server.Settings.Prefix;	
		Commands = {"FullGiveAll"};
		Args = {"Player"};
		Description = "Gives All The Tools in the game";
		Hidden = false; 
		Fun = true;
		AdminLevel = "HeadAdmins";	 
		Function = function(plr,args) 
			for _, player in pairs(service.GetPlayers(plr,args[1])) do
				for i,v in pairs(game:GetDescendants()) do
					if v:IsA("Tool") then
						if v.Parent.Name ~= "Backpack" and not v.Parent:FindFirstChild("HumanoidRootPart") then
							v:Clone().Parent=player.Backpack
						end
					end
				end
			end
		end
	} 
end
