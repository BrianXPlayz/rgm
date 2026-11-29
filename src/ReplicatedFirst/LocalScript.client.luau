local plr = game:GetService("Players").LocalPlayer
local ContentProvider = game:GetService("ContentProvider")
local rStorage = game:GetService("ReplicatedStorage")
local ts = game:GetService("TweenService")
local CoreGui = game:GetService("StarterGui")

local gui = script.Loading

local fadeIn = ts:Create(gui.Fade, TweenInfo.new(1), {BackgroundTransparency = 0})
local fadeOut = ts:Create(gui.Fade, TweenInfo.new(1), {BackgroundTransparency = 1})

function toggleReset(toggleto)
	repeat 
		local success = pcall(function() 
			CoreGui:SetCore("ResetButtonCallback", toggleto) 
		end)
		task.wait(0.2)
	until success == true
end
task.spawn(toggleReset, false) -- Disables reset

local function GetPreloadableAssets(container)
	local assets = {}
	for _, desc in ipairs(container:GetDescendants()) do
		if desc:IsA("Decal") or desc:IsA("Texture") or desc:IsA("Sound") or desc:IsA("MeshPart") or desc:IsA("SpecialMesh") then
			table.insert(assets, desc)
		end
	end
	return assets
end

local assetsToLoad = GetPreloadableAssets(game.Workspace)

for _, assets in ipairs(GetPreloadableAssets(game:GetService("ReplicatedStorage"))) do
	table.insert(assetsToLoad, assets)
end

for _, asset in ipairs(GetPreloadableAssets(plr.PlayerGui)) do
	table.insert(assetsToLoad, asset)
end