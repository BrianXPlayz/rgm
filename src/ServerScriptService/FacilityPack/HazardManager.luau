local module = {}

-- Services
const sStorage = game:GetService("ServerStorage")
const rStorage = game:GetService("ReplicatedStorage")
const events = rStorage:WaitForChild("Events")
const sScriptService = game:GetService("ServerScriptService")

-- VERY IMPORTANT: Adjacency Matrix (?)
const matrix = {
	
}

function module.Initiate(plr)
	local facility = game.Workspace.Facilities:WaitForChild(plr.Name)
	local connections = {}
	
	-- LITERALLY everything is in here
	
	
	-- After the player leaves
	local function cleanup()
		
	end
	
	facility.Destroying:Connect(cleanup)
end

return module