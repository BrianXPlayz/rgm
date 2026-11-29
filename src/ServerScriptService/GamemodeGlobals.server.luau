local scorer = require(script.Parent:WaitForChild("Scorer"))

local rStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local gEvents = rStorage:WaitForChild("Events"):WaitForChild("Gamemodes")

--[[
STATE MANAGER
We actually track whether a player is in a gamemode.
For maximum smoothness, you can 
]]

