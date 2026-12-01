return function(Vargs)
	local server = Vargs.Server
	local service = Vargs.Service
	local Settings = server.Settings
	local Functions, Commands, Admin, Anti, Core, HTTP, Logs, Remote, Process, Variables, Deps =
		server.Functions, server.Commands, server.Admin, server.Anti, server.Core, server.HTTP, server.Logs, server.Remote, server.Process, server.Variables, server.Deps
	local TeleportService: TeleportService = service.TeleportService
	local Players: Players = service.Players
	local server, service = Vargs.Server, Vargs.Service


	server.Commands.TempSet = {
		Prefix = server.Settings.Prefix;	
		Commands = {"tempset"};
		Args = {"Value"};
		Description = "Set the reactor temperature.";
		Hidden = false; 
		Fun = true;
		AdminLevel = "HeadAdmins";	 
		Function = function(plr,args) 
			game.ServerStorage.CoreStats.Temp.Value = args[1]
		end
	} 
end
