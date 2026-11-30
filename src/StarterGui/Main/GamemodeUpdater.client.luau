local rStorage = game:GetService("ReplicatedStorage")
local gEvents = rStorage:WaitForChild("Events"):WaitForChild("Gamemodes")
local gInfo = require(rStorage:WaitForChild("Modules"):WaitForChild("Databases"):WaitForChild("ModeInfo"))
local cService = game:GetService("CollectionService")

local plr = game:GetService("Players").LocalPlayer

-- Tagged elements to update
local cached = {
	
}

-- Actual important shi hide
local runStats = {}
local runInfo = nil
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

function uiUpdate()
	-- GRADING updates
	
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
	
	preservedUpdate(theInfo, runStats)
end
gEvents:WaitForChild("UpdateData").OnClientEvent:Connect(update)
gEvents:WaitForChild("ReliableUpdateData").OnClientEvent:Connect(function(run)
	update(run, true)
end)

function reset(gamemode, id)
	runStats = {}
	runInfo = 
	latest = 0
	currentStart = id
end
gEvents:WaitForChild("ModeStarted").OnClientEvent:Connect(reset)

function onRunGUI(gui)
	if gui:GetAttribute("GUIType") == nil then
		return nil
	end
	
	if cached[gui:GetAttribute("GUIType")] == nil then
		cached[gui:GetAttribute("GUIType")] = {}
	end
	cached[gui:GetAttribute("GUIType")][gui] = true
	
	local function onDest()
		-- Uncache
		cached[gui:GetAttribute("GUIType")][gui] = nil
	end
	gui.Destroying:Once(onDest)
end

for _, gui in pairs(cService:GetTagged("RunGUI")) do
	onRunGUI(gui)
end
cService:GetInstanceAddedSignal("RunGUI"):Connect(onRunGUI)