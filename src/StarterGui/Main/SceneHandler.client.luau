local rStorage = game:GetService("ReplicatedStorage")
local events = rStorage:WaitForChild("Events")
local ts = game:GetService("TweenService")

local plr = game:GetService("Players").LocalPlayer

local facility = game.Workspace:WaitForChild("Facilities"):WaitForChild(plr.Name)

-- instead of cutscene handler, everything is inline
function ready(startTime)
	-- ready go
	
end

const binds = {
	ReadyGo = ready
}

function startScene(name, ...)
	if binds[name] then
		task.spawn(binds[name], ...)
	end
end

events:WaitForChild("Gamemodes"):WaitForChild("Scene").OnClientEvent:Connect(startScene)