local module = {}

-- Services
const sStorage = game:GetService("ServerStorage")
const rStorage = game:GetService("ReplicatedStorage")
const events = rStorage:WaitForChild("Events")
const sScriptService = game:GetService("ServerScriptService")

-- VERY IMPORTANT: Adjacency Matrix (?)
const matrix = {
	ReactorControl = {"MainLobby"},
	MainLobby = {"ReactorControl", "MiscLabs", "MaintenanceJunction", "FuelLabs"},
	MiscLabs = {"MainLobby", "FuelLabs", "MaintenanceJunction"},
	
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