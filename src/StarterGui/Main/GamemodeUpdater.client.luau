local rStorage = game:GetService("ReplicatedStorage")
local gEvents = rStorage:WaitForChild("Events"):WaitForChild("Gamemodes")

local plr = game:GetService("Players").LocalPlayer

-- Actual important shi hide
local runInfo = {}
local latest = 0
local currentStart = 0

function preservedUpdate(newInfo, parent)
	-- Put ONLY changes in newInfo into parent
	for i, v in pairs(newInfo) do
		if type(v) == "table" then
			parent[i] = parent[i] or {}
			preservedUpdate(v, parent[i])
		else
			parent[i] = v
		end
	end
	-- Because luau does pointers, it's edited in plce
end

function update(theInfo, reliable)
	if not reliable then
		if theInfo.Origin and theInfo.Origin < latest then
			return -- OUT OF ORDER
		elseif theInfo.Origin then
			latest = theInfo.Origin
		end
	end
	-- ID check
	if theInfo.ID ~= currentStart then
		return
	end
	
	preservedUpdate(theInfo, runInfo)
end
gEvents:WaitForChild("UpdateData").OnClientEvent:Connect(update)
gEvents:WaitForChild("ReliableUpdateData").OnClientEvent:Connect(function(run)
	update(run, true)
end)

function reset(id)
	runInfo = {}
	latest = 0
	currentStart = id
end
gEvents:WaitForChild("ModeStarted").OnClientEvent:Connect(reset)