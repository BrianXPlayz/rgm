local plr = game:GetService("Players").LocalPlayer
local ContentProvider = game:GetService("ContentProvider")
local rStorage = game:GetService("ReplicatedStorage")
local ts = game:GetService("TweenService")
local CoreGui = game:GetService("StarterGui")

local gui = script.Loading
gui.Parent = plr.PlayerGui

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

plr.PlayerGui:WaitForChild("Main").Enabled = false

gui.Frame.Content.Current.Text = "Preloading ReplicatedStorage"
for _, assets in ipairs(GetPreloadableAssets(game:GetService("ReplicatedStorage"))) do
	table.insert(assetsToLoad, assets)
end

gui.Frame.Content.Current.Text = "Preloading your GUI"
for _, asset in ipairs(GetPreloadableAssets(plr.PlayerGui)) do
	table.insert(assetsToLoad, asset)
end

gui.Frame.Content.Current.Text = "Waiting for your facility"
local facility = game.Workspace:WaitForChild("Facilities"):WaitForChild(plr.Name)

local total = #assetsToLoad
if total == 0 then total = 1 end

local music = plr.PlayerGui:WaitForChild("Music"):WaitForChild("MusicManager")
music.PlaySong:Fire("rbxassetid://9047050075", nil, nil, "Other Song", nil, nil, nil, true)

gui.Frame.Content.Count.Text = "0/"..tostring(total)

local connect = nil
local last25 = {}
local BATCH_SIZE = 30

-- Loading
for i = 1, total, BATCH_SIZE do
	local batch = {}
	for j = i, math.min(i + BATCH_SIZE - 1, total) do
		table.insert(batch, assetsToLoad[j])
	end

	local currentAsset = assetsToLoad[i]
	if currentAsset then
		gui.Frame.Content.Current.Text = "Loading <b> "..currentAsset.Name.."</b>"
	end
	ContentProvider:PreloadAsync(batch)
	loaded = math.min(i + BATCH_SIZE - 1, total)
	gui.Frame.Content.Count.Text = tostring(loaded).."/"..tostring(total)

	gui.Frame.Content.Progress.Size = UDim2.new((loaded/total), 0, 0.025, 0)
	task.wait()

	table.insert(last25, os.clock())
	if #last25 > 25 then
		table.remove(last25, 1)
		diff = last25[#last25] - last25[1]
		local timeleft = diff * ((total - loaded) / 25)
		estimate = os.clock() + timeleft
	end
	task.wait()
end

if connect then
	connect:Disconnect()
end

gui.Frame.Content.Heading.Text = "All done!"
fadeOut:Play()
task.wait(2)
gui.Frame.Visible = false
toggleReset(true)
plr.PlayerGui.Main.Enabled = true
fadeIn:Play()
task.wait(1)
gui:Destroy()