local module = {}

local Facilities = game.Workspace:WaitForChild("Facilities")
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

local handlers = {}

function module.Initiate(facility)
	if facility.Parent ~= Facilities then return end
	if handlers[facility] then return handlers[facility] end
	
	-- Returns a running copy of facility pack
	handlers[facility] = {}
	
	for i, v in pairs(script:GetChildren()) do
		if v:IsA("ModuleScript") then
			pcall(function()
				handlers[facility][v.Name] = require(v).Initiate(facility)
			end)
		end
	end
	
	facility.Destroying:Connect(function()
		handlers[facility] = nil
	end)
	
	return handlers[facility]
end

function module.Reset(facility)
	if facility.Parent ~= Facilities then return end
	if handlers[facility] then return handlers[facility] end
	
	for i, v in handlers[facility] do
		v.Reset()
	end
end

function module:Get(facility)
	return handlers[facility]
end

return module