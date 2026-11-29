local module = {}

-- Services
const sStorage = game:GetService("ServerStorage")
const rStorage = game:GetService("ReplicatedStorage")
const events = rStorage:WaitForChild("Events")
const sScriptService = game:GetService("ServerScriptService")

-- VERY IMPORTANT: Adjacency Matrix (?)
const matrix = {
	ReactorControl = {
		MainLobby = "EdgeA"
	},
	MainLobby = {
		ReactorControl = "EdgeA",
		MiscLabs = "EdgeB",
		MaintenanceJunction = "EdgeC",
		FuelLabs = "EdgeD",
	},
	MiscLabs = {
		MainLobby = "EdgeB",
		SciJunction = "EdgeE",
	},
	MaintenanceJunction = {
		ReacOpsHQ = "EdgeF",
		MainLobby = "EdgeC",
		Cafeteria = "EdgeG",
		MaintenanceHQ = "EdgeH",
	},
	MaintenanceHQ = {
		MaintenanceJunction = "EdgeH"
	},
	Cafeteria = {
		MaintenanceJunction = "EdgeG"
	},
	ReacOpsHQ = {
		MaintenanceJunction = "EdgeF",
		StorageA = "EdgeI",
		LiquidTanks = "EdgeJ",
	},
	SciJunction = {
		MiscLabs = "EdgeE",
		FuelLabs = "EdgeK",
		Server = "EdgeL",
		Turbine = "EdgeM",
	},
	FuelLabs = {
		SciJunction = "EdgeK",
		MainLobby = "EdgeD",
		StorageB = "EdgeN",
	},
	Server = {
		SciJunction = "EdgeL",
	},
	Turbine = {
		SciJunction = "EdgeM",
		Entrance = "EdgeO"
	},
	StorageB = {
		FuelLabs = "EdgeN",
		Entrance = "EdgeQ",
		BreakRoom = "EdgeS",
	},
	BreakRoom = {
		StorageB = "EdgeS",
		Entrance = "EdgeT",
		MiningOps = "EdgeU",
		Conference = "EdgeV",
	},
	Conference = {
		BreakRoom = "EdgeV",
		MiningOps = "EdgeW",
		Entrance = "EdgeX",
	},
	MiningOps = {
		Conference = "EdgeW",
		BreakRoom = "EdgeU",
		Entrance = "EdgeY",
		StorageA = "EdgeZ",
	},
	StorageA = {
		ReacOpsHQ = "EdgeI",
		MiningOps = "EdgeZ",
	},
	LiquidTanks = {
		ReacOpsHQ = "EdgeJ"
	},
	Entrance = {
		MiningOps = "EdgeY",
		Conference = "EdgeX",
		BreakRoom = "EdgeT",
		StorageB = "EdgeQ",
		Turbine = "EdgeO"
	},
	
}
const edges = {
	EdgeA = {}, -- ReactorControl - MainLobby
	EdgeB = {}, -- MainLobby - MiscLabs
	EdgeC = {}, -- MainLobby - MaintenanceJunction
	EdgeD = {}, -- MainLobby - FuelLabs
	EdgeE = {}, -- MiscLabs - SciJunction
	EdgeF = {}, -- ReacOpsHQ - MaintenanceJunction
	EdgeG = {}, -- MaintenanceJunction - Cafeteria
	EdgeH = {}, -- MaintenanceJunction - MaintenanceHQ
	EdgeI = {}, -- ReacOpsHQ - StorageA
	EdgeJ = {}, -- ReacOpsHQ - LiquidTanks
	EdgeK = {}, -- FuelLabs - SciJunction
	EdgeL = {}, -- SciJunction - Server
	EdgeM = {}, -- SciJunction - Turbine
	EdgeN = {}, -- StorageB - FuelLabs
	EdgeO = {}, -- Turbine - Entrance
	EdgeQ = {}, -- StorageB - Entrance
	EdgeS = {}, -- BreakRoom - StorageB
	EdgeT = {}, -- BreakRoom - Entrance
	EdgeU = {}, -- MiningOps - BreakRoom
	EdgeV = {}, -- Conference - BreakRoom
	EdgeW = {}, -- MiningOps - Conference
	EdgeX = {}, -- Conference - Entrance
	EdgeY = {}, -- MiningOps - Entrance
	EdgeZ = {}, -- StorageA - MiningOps
}

function module.Initiate(facility)
	local retState = {}
	local connections = {}
	
	local obstacles = facility:WaitForChild("Obstacles")
	local active = {} -- Active obstacles
	
	local chains = {} -- For players chaining obstacles
	
	-- LITERALLY everything is in here
	function retState.EnableObstacle()
		
	end
	
	function retState:GetLink()
		return active
	end
	
	-- After the player leaves
	local function cleanup()
		
	end
	
	facility.Destroying:Connect(cleanup)
	
	return retState
end

return module