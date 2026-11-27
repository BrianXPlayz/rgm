local settings = {};
local Settings = settings;
local descs = {};

settings.HideScript = true
settings.DataStore = "BCI-55777bH290cG15"
settings.DataStoreKey = "9FD0A186-214C-4A38-BBE7-D0B10FCD39AC"
settings.DataStoreEnabled = true
settings.LocalDatastore = false

settings.Storage = game:GetService("ServerStorage")
settings.RecursiveTools = true

settings.Theme = "Default"
settings.MobileTheme = "Mobilius"
settings.DefaultTheme = "Default"

settings.Ranks = {
	["Moderator"] = {
		Level = 100,
		Users = {"Group:32962952:200"}
	},
	["Admin"] = {
		Level = 1100,
		Users = {"Group:32962952:254"}
	},
	["Game Owner"] = {
		Level = 1300,
		Users = {"Group:32962952:255"}
	},
	["Developer"] = {
		Level = 1200,
		Users = {"Group:32962952:250","xRainbowFusionx", "ncamp99", "PioTheDeveloper"}
	},
};

settings.Permissions = {
	"s:900",
};

settings.Aliases = {
	[":examplealias <player> <fireColor>"] = ":ff <player> | :fling <player> | :fire <player> <fireColor>"
};

settings.Banned = {}
settings.Muted = {}
settings.Blacklist = {}
settings.Whitelist = {}

settings.MusicList = {}
settings.CapeList = {}
settings.InsertList = {}

settings.OnStartup = {}
settings.OnJoin = {}
settings.OnSpawn = {}

settings.SaveAdmins = true
settings.LoadAdminsFromDS = true
settings.WhitelistEnabled = false

settings.Prefix = ";"
settings.PlayerPrefix = "!"
settings.SpecialPrefix = ""
settings.SplitKey = " "
settings.BatchKey = "|"
settings.ConsoleKeyCode = "Quote"

settings.Commands = {
	ExampleCommand1 = {
		Prefix = Settings.Prefix;
		Commands = {"examplecommand1", "examplealias1", "examplealias2"};
		Args = {"arg1", "arg2", "etc"};
		Description = "Example command";
		AdminLevel = 100;
		Filter = true;
		Hidden = true;
		Disabled = true;
		Function = function(plr: Player, args: {string}, data)
			print("This is 'arg1':", tostring(args[1]))
			print("This is 'arg2':", tostring(args[2]))
			print("This is 'etc'(arg 3):", tostring(args[3]))
			error("this is an example error :o !")
		end
	};
}

settings.CommandCooldowns = {
--[[
	REFERENCE:
		command_full_name: The name of a command (e.g. :cmds)

	[command_full_name] = {
		Player = 0;
		Server = 0;
		Cross = 0;
	}
]]	
}

settings.HttpWait = 60
settings.Trello_Enabled = false
settings.Trello_Primary = ""
settings.Trello_Secondary = {}
settings.Trello_AppKey = ""
settings.Trello_Token = ""
settings.Trello_HideRanks = false

settings.G_API = true
settings.G_Access = false
settings.G_Access_Key = "Example_Key"
settings.G_Access_Perms = "Read"

settings.Allowed_API_Calls = {
	Client = false;				-- Allow access to the Client (not recommended)
	Settings = false;			-- Allow access to settings (not recommended)
	DataStore = false;			-- Allow access to the DataStore (not recommended)
	Core = false;				-- Allow access to the script's core table (REALLY not recommended)
	Service = false;			-- Allow access to the script's service metatable
	Remote = false;				-- Communication table
	HTTP = false; 				-- HTTP-related things like Trello functions
	Anti = false;				-- Anti-Exploit table
	Logs = false;
	UI = false;					-- Client UI table
	Admin = false;				-- Admin related functions
	Functions = false;			-- Functions table (contains functions used by the script that don't have a subcategory)
	Variables = true;			-- Variables table
	API_Specific = true;		-- API Specific functions
}

settings.FunCommands = true
settings.PlayerCommands = true
settings.CommandFeedback = false
settings.CrossServerCommands = true
settings.ChatCommands = true
settings.CreatorPowers = true
settings.CodeExecution = true
settings.SilentCommandDenials = false
settings.OverrideChatCallbacks = true

settings.BanMessage = "Banned"
settings.LockMessage = "Not Whitelisted"
settings.SystemTitle = "System Message"

settings.MaxLogs = 5000
settings.SaveCommandLogs = true
settings.Notification = true
settings.SongHint = true
settings.TopBarShift = false
settings.Messages = {}
settings.AutoClean = false
settings.AutoCleanDelay = 60
settings.AutoBackup = false

settings.Console = true
settings.Console_AdminsOnly = false

settings.HelpSystem = false
settings.HelpButton = false
settings.HelpButtonImage = "rbxassetid://357249130"

settings.DonorCapes = true
settings.DonorCommands = true
settings.LocalCapes = false

settings.Detection = true
settings.CheckClients = true

settings.ExploitNotifications = true
settings.CharacterCheckLogs = false
settings.AntiNoclip = true
settings.AntiRootJointDeletion = false
settings.AntiMultiTool = true
settings.AntiGod = false
-- settings.AntiHumanoidDeletion and settings.ProtectHats have been superseded Workspace.RejectCharacterDeletions

settings.AntiSpeed = true
settings.AntiBuildingTools = true
settings.AntiAntiIdle = false
settings.ExploitGuiDetection = true

-----------------------------------------------------------------------------------------------------------------------------------------------------------------------

descs.HideScript = [[ Disable if your game saves; When the game starts the Adonis_Loader model will be hidden so other scripts cannot access the settings module ]]
descs.DataStore = [[ DataStore the script will use for saving data; Changing this will lose any saved data ]]
descs.DataStoreKey = [[ Key used to encode all datastore entries; Changing this will lose any saved data ]]
descs.DataStoreEnabled = [[ Disable if you don't want settings and admins to be saveable in-game; PlayerData will still save ]]
descs.LocalDatastore = [[ If this is turned on, a mock DataStore will forcibly be used instead and shall never save across servers ]]

descs.Storage = [[ Where things like tools are stored ]]
descs.RecursiveTools = [[ Whether tools that are included in sub-containers within settings.Storage will be available via the :give command (useful if your tools are organized into multiple folders) ]]

descs.Theme = [[ UI theme; ]]
descs.MobileTheme = [[ Theme to use on mobile devices; Mobile themes are optimized for smaller screens; Some GUIs are disabled ]]
descs.DefaultTheme = [[ Theme to be used as a replacement for "Default". The new replacement theme can still use "Default" as its Base_Theme however any other theme that references "Default" as its redirects to this theme. ]]

descs.Ranks = [[ All admin permission level ranks; ]];
descs.Moderators = [[ Mods; Format: {"Username"; "Username:UserId"; UserId; "Group:GroupId:GroupRank"; "Group:GroupId"; "Item:ItemID";} ]]
descs.Admins = [[ Admins; Format: {"Username"; "Username:UserId"; UserId; "Group:GroupId:GroupRank"; "Group:GroupId"; "Item:ItemID";} ]]
descs.HeadAdmins = [[ Head Admins; Format: {"Username"; "Username:UserId"; UserId; "Group:GroupId:GroupRank"; "Group:GroupId"; "Item:ItemID";} ]]
descs.Creators = [[ Anyone to be identified as a place owner; Format: {"Username"; "Username:UserId"; UserId; "Group:GroupId:GroupRank"; "Group:GroupId"; "Item:ItemID";} ]]

descs.Permissions = [[ Command permissions; Format: {"Command:NewLevel";} ]]
descs.Aliases = [[ Command aliases; Format: {[":alias <arg1> <arg2> ..."] = ":command <arg1> <arg2> ..."} ]]

descs.Commands = [[ Custom commands ]]
descs.Banned = [[ List of people banned from the game; Format: {"Username"; "Username:UserId"; UserId; "Group:GroupId:GroupRank"; "Group:GroupId"; "Item:ItemID";} ]]
descs.Muted = [[ List of people muted; Format: {"Username"; "Username:UserId"; UserId; "Group:GroupId:GroupRank"; "Group:GroupId"; "Item:ItemID";} ]]
descs.Blacklist = [[ List of people banned from using admin; Format: {"Username"; "Username:UserId"; UserId; "Group:GroupId:GroupRank"; "Group:GroupId"; "Item:ItemID";}	]]
descs.Whitelist = [[ People who can join if whitelist enabled; Format: {"Username"; "Username:UserId"; UserId; "Group:GroupId:GroupRank"; "Group:GroupId"; "Item:ItemID";} ]]
descs.MusicList = [[ List of songs to appear in the script; Format: {{Name = "somesong",ID = 1234567},{Name = "anotherone",ID = 1243562}} ]]
descs.CapeList = [[ List of capes; Format: {{Name = "somecape",Material = "Fabric",Color = "Bright yellow",ID = 12345567,Reflectance = 1},{etc more stuff here}} ]]
descs.InsertList = [[ List of models to appear in the script; Format: {{Name = "somemodel",ID = 1234567},{Name = "anotherone",ID = 1243562}} ]]
descs.CustomRanks = [[ List of custom AdminLevel ranks			  Format: {RankName = {"Username"; "Username:UserId"; UserId; "Group:GroupId:GroupRank"; "Group:GroupId"; "Item:ItemID";};} ]]

descs.OnStartup = [[ List of commands ran at server start								Format: {":notif TestNotif"} ]]
descs.OnJoin = [[ List of commands ran as player on join (ignores adminlevel)		Format: {":cmds"} ]]
descs.OnSpawn = [[ List off commands ran as player on spawn (ignores adminlevel)	Format: {"!fire Really red",":ff me"} ]]

descs.SaveAdmins = [[ If true anyone you :mod, :admin, or :headadmin in-game will save]]
descs.LoadAdminsFromDS = [[ If false, any admins saved in your DataStores will not load ]]
descs.WhitelistEnabled = [[ If true enables the whitelist/server lock; Only lets admins & whitelisted users join ]]

descs.Prefix = [[ The : in :kill me ]]
descs.PlayerPrefix = [[ The ! in !donate; Mainly used for commands that any player can run ]]
descs.SpecialPrefix = [[ Used for things like "all", "me" and "others" (If changed to ! you would do :kill !me) ]]
descs.SplitKey = [[ The space in :kill me (eg if you change it to / :kill me would be :kill/me) ]]
descs.BatchKey = [[ :kill me | :ff bob | :explode scel ]]
descs.ConsoleKeyCode = [[ Keybind to open the console ]]

descs.HttpWait = [[ How long things that use the HttpService will wait before updating again ]]
descs.Trello_Enabled = [[ Are the Trello features enabled? ]]
descs.Trello_Primary = [[ Primary Trello board ]]
descs.Trello_Secondary = [[ Secondary Trello boards; Format: {"BoardID";"BoardID2","etc"} ]]
descs.Trello_AppKey = [[ Your Trello AppKey; Link: https://trello.com/app-key ]]
descs.Trello_Token = [[ Trello token (DON'T SHARE WITH ANYONE!); Link: https://trello.com/1/connect?name=Trello_API_Module&response_type=token&expires=never&scope=read,write&key=YOUR_APP_KEY_HERE ]]
descs.Trello_HideRanks = [[ If true, Trello-assigned ranks won't be shown in the admins list UI (accessed via :admins) ]]

descs.G_API = [[ If true, allows other server scripts to access certain functions described in the API module through _G.Adonis ]]
descs.G_Access = [[ If enabled, allows other scripts to access Adonis using _G.Adonis.Access; Scripts will still be able to do things like _G.Adonis.CheckAdmin(player) ]]
descs.G_Access_Key = [[ Key required to use the _G access API; Example_Key will not work for obvious reasons ]]
descs.G_Access_Perms = [[ Access perms level ]]
descs.Allowed_API_Calls = [[ Allowed calls ]]

descs.FunCommands = [[ Are fun commands enabled? ]]
descs.PlayerCommands = [[ Are players commands enabled? ]]
descs.CommandFeedback = [[ Should players be notified when commands with non-obvious effects are run on them? ]]
descs.CrossServerCommands = [[ Are commands which affect more than one server enabled? ]]
descs.ChatCommands = [[ If false you will not be able to run commands via the chat; Instead, you MUST use the console or you will be unable to run commands ]]
descs.SilentCommandDenials = [[ If true, there will be no differences between the error messages shown when a user enters an invalid command and when they have insufficient permissions for the command ]]
descs.OverrideChatCallbacks = [[ If the TextChatService ShouldDeliverCallbacks of all channels are overridden by Adonis on load. Required for muting ]]

descs.BanMessage = [[ Message shown to banned users ]]
descs.LockMessage = [[ Message shown to people when they are kicked while the game is :slocked ]]
descs.SystemTitle = [[ Title to display in :sm ]]

descs.CreatorPowers = [[ Gives me creator-level admin; This is strictly used for debugging; I can't debug without access to the script and specific owner commands ]]
descs.MaxLogs = [[ Maximum logs to save before deleting the oldest; Too high can lag the game ]]
descs.SaveCommandLogs = [[ If command logs are saved to the datastores ]]
descs.Notification = [[ Whether or not to show the "You're an admin" and "Updated" notifications ]]
descs.CodeExecution = [[ Enables the use of code execution in Adonis; Scripting related and a few other commands require this ]]
descs.SongHint = [[ Display a hint with the current song name and ID when a song is played via :music ]]
descs.TopBarShift = [[ By default hints and notifs will appear from the top edge of the window. Set this to true if you don't want hints/notifications to appear in that region. ]]

descs.Messages = [[ A list of notification messages to show HeadAdmins and above on join ]]

descs.AutoClean = [[ Will auto clean workspace of things like hats and tools ]]
descs.AutoBackup = [[ (not recommended) Run a map backup command when the server starts, this is mostly useless as clients cannot modify the server. To restore the map run :restoremap ]]
descs.AutoCleanDelay = [[ Time between auto cleans ]]

descs.CustomChat = [[ Custom chat ]]
descs.PlayerList = [[ Custom playerlist ]]

descs.Console = [[ Command console ]]
descs.Console_AdminsOnly = [[ Makes it so if the console is enabled, only admins will see it ]]

descs.DonorCommands = [[ Show your support for the script and let donors use commands like !sparkles ]]
descs.DonorCapes = [[ Determines if donors have capes ]]
descs.LocalCapes = [[ Makes Donor capes local instead of removing them ]]

descs.HelpSystem = [[ Allows players to call admins for help using !help ]]
descs.HelpButton = [[ Shows a little help button in the bottom right corner ]]
descs.HelpButtonImage = [[ Change this to change the help button's image ]]

descs.Detection = [[ (Extremely important, makes all protection systems work) A global toggle for all the other protection settings ]]
descs.CheckClients = [[ (Important, makes sure Adonis clients are connected to the server) Checks clients every minute or two to make sure they are still active ]]

descs.SongHint = [[ Display a hint with the current song name and ID when a song is played via :music ]]
descs.TopBarShift = [[ By default hints and notifs will appear from the top edge of the window, this is achieved by offsetting them by -35 into the transparent region where Roblox buttons menu/chat/leaderstat buttons are. Set this to true if you don't want hints/notifications to appear in that region. ]]

descs.Messages = [[ A list of notification messages to show HeadAdmins and above on join ]]

descs.AutoClean = [[ Will auto clean workspace of things like hats and tools ]]
descs.AutoBackup = [[ (not recommended) Run a map backup command when the server starts, this is mostly useless as clients cannot modify the server. To restore the map run :restoremap ]]
descs.AutoCleanDelay = [[ Time between auto cleans ]]

descs.CustomChat = [[ Custom chat ]]
descs.PlayerList = [[ Custom playerlist ]]

descs.Console = [[ Command console ]]
descs.Console_AdminsOnly = [[ Makes it so if the console is enabled, only admins will see it ]]

descs.DonorCommands = [[ Show your support for the script and let donors use commands like !sparkles ]]
descs.DonorCapes = [[ Determines if donors have capes ]]
descs.LocalCapes = [[ Makes Donor capes local instead of removing them ]]

descs.HelpSystem = [[ Allows players to call admins for help using !help ]]
descs.HelpButton = [[ Shows a little help button in the bottom right corner ]]
descs.HelpButtonImage = [[ Sets the image used for the Adonis help button above. ]]

descs.Detection = [[ Attempts to detect certain known exploits ]]
descs.CheckClients = [[ Checks clients every minute or two to make sure they are still active ]]

descs.ExploitNotifications = [[ Notify all moderators and higher-ups when a player is kicked or crashed from the AntiExploit ]]
descs.CharacterCheckLogs = [[If the character checks appear in exploit logs and exploit notifications]]
descs.AntiNoclip = [[ Attempts to detect noclipping and kills the player if found ]]
descs.AntiRootJointDeletion = [[ Attempts to detect paranoid and kills the player if found ]]
descs.AntiMultiTool = [[ Prevents multitool and because of that many other exploits ]]
descs.AntiGod = [[ If a player does not respawn when they should have they get respawned ]]

descs.AntiSpeed = [[ (Client-Sided) Attempts to detect speed exploits ]]
descs.AntiBuildingTools = [[ (Client-Sided) Attempts to detect any HopperBin(s)/Building Tools added to the client ]]
descs.AntiAntiIdle = [[ (Client-Sided) Kick the player if they are using an anti-idle exploit. Highly useful for grinding/farming games ]]
descs.ExploitGuiDetection = [[ (Client-Sided) If any exploit GUIs are found in the CoreGui the exploiter gets kicked (If you use StarterGui:SetCore("SendNotification") with an image this will kick you) ]]

order = {
	"HideScript";
	"DataStore";
	"DataStoreKey";
	"DataStoreEnabled";
	"LocalDatastore";
	" ";
	"Storage";
	"RecursiveTools";
	" ";
	"Theme";
	"MobileTheme";
	"DefaultTheme";
	" ";
	"Ranks";
	" ";
	"Permissions";
	"Aliases";
	" ";
	"Commands";
	"Banned";
	"Muted";
	"Blacklist";
	"Whitelist";
	"MusicList";
	"CapeList";
	"InsertList";
	"CustomRanks";
	" ";
	"OnStartup";
	"OnJoin";
	"OnSpawn";
	" ";
	"SaveAdmins";
	"WhitelistEnabled";
	" ";
	"Prefix";
	"PlayerPrefix";
	"SpecialPrefix";
	"SplitKey";
	"BatchKey";
	"ConsoleKeyCode";
	" ";
	"HttpWait";
	"Trello_Enabled";
	"Trello_Primary";
	"Trello_Secondary";
	"Trello_AppKey";
	"Trello_Token";
	"Trello_HideRanks";
	" ";
	"G_API";
	"G_Access";
	"G_Access_Key";
	"G_Access_Perms";
	"Allowed_API_Calls";
	" ";
	"FunCommands";
	"PlayerCommands";
	"CommandFeedback";
	"CrossServerCommands";
	"ChatCommands";
	"CreatorPowers";
	"CodeExecution";
	"SilentCommandDenials";
	"OverrideChatCallbacks";
	" ";
	"BanMessage";
	"LockMessage";
	"SystemTitle";
	" ";
	"MaxLogs";
	"SaveCommandLogs";
	"Notification";
	"SongHint";
	"TopBarShift";
	"";
	"AutoClean";
	"AutoCleanDelay";
	"AutoBackup";
	" ";
	"CustomChat";
	"PlayerList";
	" ";
	"Console";
	"Console_AdminsOnly";
	" ";
	"HelpSystem";
	"HelpButton";
	"HelpButtonImage";
	" ";
	"DonorCommands";
	"DonorCapes";
	"LocalCapes";
	" ";
	"Detection";
	"CheckClients";
	" ";
	"ExploitNotifications";
	"CharacterCheckLogs";
	"AntiNoclip";
	"AntiRootJointDeletion";
	"AntiMultiTool";
	"AntiGod";
	" ";
	"AntiSpeed";
	"AntiBuildingTools";
	"AntiAntiIdle";
	"ExploitGuiDetection";
}

return {Settings = settings, Descriptions = descs, Order = order}