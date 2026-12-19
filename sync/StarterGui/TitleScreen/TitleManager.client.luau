-- Services
local plr = game.Players.LocalPlayer
const ts = game:GetService("TweenService")
const rStorage = game:GetService("ReplicatedStorage")
const facilities = game.Workspace:WaitForChild("Facilities")
const RunService = game:GetService("RunService")
const Players = game:GetService("Players")

-- Modules
local gInfo = require(rStorage:WaitForChild("Modules"):WaitForChild("Databases"):WaitForChild("ModeInfo"))
local rInfo = require(rStorage.Modules:WaitForChild("RankHandler"))
const ranks = rInfo:GetRanks()

-- Items
local gui = script.Parent
local license = gui.MainMenu.Content.License
local camera = game.Workspace.CurrentCamera
const bpm = 125
const beatLength = 60/bpm
local db = false
local records = {}

const blurbs = {
	"how grandmaster...", "*ball core impressed*", "not even a core game",
	"YA YA YA YA YA", "COOL!", "water without ice",
	"PREDICTABO", "certified KONMAI quality", "never missed a beat"
}
local pool = table.clone(blurbs)

-- Tweens
local infoIn = TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
local infoOut = TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
local infoLine = TweenInfo.new(0.5, Enum.EasingStyle.Linear, Enum.EasingDirection.In)
local infoPulse = TweenInfo.new(0.5, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1, true)

local tweens = {
	Title = {
		Flash = ts:Create(gui:WaitForChild("Title"), infoLine, {BackgroundTransparency = 1})
	},
}

-- Initiations
local promptTween = ts:Create(gui.Title.Prompt, infoPulse, {TextTransparency = 1, TextStrokeTransparency = 1})
promptTween:Play()
license.Icon.Image = Players:GetUserThumbnailAsync(plr.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size352x352)
license.Username.Text = "@"..plr.Name
license.DisplayName.Text = plr.DisplayName

-- Helpers
function formatTime(val)
	local mins = math.floor(val/60)
	local secs = math.fmod(math.floor(val), 60)
	local msec = math.fmod(math.floor(val * 1000), 1000)
	local mString = tostring(msec)

	if secs < 10 then
		secs = "0"..tostring(secs)
	end
	for i = 1, 2 do
		if msec < 10^i then
			mString = "0"..mString
		end
	end
	return tostring(mins)..":"..tostring(secs).."."..mString
end
function format_int(number, places) -- credit to Bart Kiers
	if type(places) == "number" then
		number = math.floor(number * 10^places)/10^places
		local cutoffs = places
		for i = 0, places do
			if number == math.floor(number * 10^i)/10^i then -- round check
				cutoffs = places - i
				break
			end
		end

		number = tostring(number)
		if cutoffs == places then -- add decimal
			number = number.."."
		end

		-- Now add zeroes
		for i = 1, cutoffs do
			number = number.."0"
		end
	end

	local i, j, minus, int, fraction = tostring(number):find('([-]?)(%d+)([.]?%d*)')
	-- reverse the int-string and append a comma to all blocks of 3 digits
	int = int:reverse():gsub("(%d%d%d)", "%1,")
	-- reverse the int-string back remove an optional comma and put the 
	-- optional minus and fractional part back
	return minus .. int:reverse():gsub("^,", "") .. fraction
end

function tween(frameExiting, frameEntering, direction)
	if db == false then
		task.spawn(function()
			db = true

			local t1 = ts:Create(frameExiting, infoIn, {Position = direction})
			local t2 = ts:Create(frameEntering, infoIn, {Position = UDim2.fromScale(0, 0)})

			if frameEntering:FindFirstChild("Tween") and frameEntering.Tween:FindFirstChild("TweenIn") then
				frameEntering.Tween.TweenIn:Fire()
				frameEntering.Position = UDim2.fromScale(0, 0)
			else
				frameEntering.Position = UDim2.new(direction.X.Scale * -1, direction.X.Offset * -1, direction.Y.Scale * -1, direction.Y.Offset * -1)
				t2:Play()
			end
			frameEntering.Visible = true

			if frameExiting:FindFirstChild("Tween") and frameExiting.Tween:FindFirstChild("TweenOut") then
				frameExiting.Tween.TweenOut:Fire()
			else
				t1:Play()
			end
			task.wait(0.4)
			frameExiting.Visible = false
			frameExiting.Position = UDim2.fromScale(0, 0)
			db = false
		end)
	end
end

local cRotation = 0
local tConnect = nil
function cameraTween(dt)
	camera = game.Workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	cRotation = (cRotation + dt * 22.5) % 360
	
	if plr:FindFirstChild("Facility") == nil or plr.Facility.Value == nil then
		return -- Nothing this frame
	end
	
	local core = plr.Facility.Value:FindFirstChild("ReactorCore")
	if core then
		camera.CFrame = core.Inner.CFrame * CFrame.Angles(0, math.rad(cRotation), 0) * CFrame.new(0, 0, 35)
	end
end

-- Ranks per mode
local records = {}
function onRecords(ta)
	records = ta
end
script.RecordUpdate.OnClientEvent:Connect(onRecords)

function onPageChange()
	local newPage = gui.ModeSelect.Content.Modes.UIPageLayout.CurrentPage
	
	if not records[newPage.Name] or not records[newPage.Name][1] then -- Placeholder
		gui.ModeSelect.Content.Record.Rank.Text = "N/A"
		gui.ModeSelect.Content.Record.Time.Text = "Never Played"
	else
		gui.ModeSelect.Content.Record.Rank.Text = records[newPage.Name][1].Rank
		gui.ModeSelect.Content.Record.Time.Text = "IN "..formatTime(records[newPage.Name][1].TotalTime)
	end
end
gui.ModeSelect.Content.Modes.UIPageLayout:GetPropertyChangedSignal("CurrentPage"):Connect(onPageChange)

-- Main functionality
function endTitle()
	if tConnect then
		tConnect:Disconnect()
		tConnect = nil
	end
	gui.Enabled = false
end
script.End.Event:Connect(endTitle)

function preTitle()
	gui.Title.Position = UDim2.fromScale(0, 0)
	gui.Title.Visible = true
	gui.Title.ClickDetect.Visible = false
	gui.Title.BackgroundColor3 = Color3.new(0, 0, 0)
	gui.Title.BackgroundTransparency = 0
	gui.Title.Prompt.Visible = false
	
	gui.Title.Heading.Text = ""
	gui.Title.Subheading.Text = ""
	task.wait(beatLength)
	gui.Title.Heading.Text = "R"
	gui.Title.Subheading.Text = "REACTOR"
	task.wait(beatLength)
	gui.Title.Heading.Text = "RG:"
	gui.Title.Subheading.Text = "REACTOR GRANDMASTERS:"
	task.wait(beatLength)
	gui.Title.Heading.Text = "RG:P"
	gui.Title.Subheading.Text = "REACTOR GRANDMASTERS: POWERFUL PULSE"
	task.wait(beatLength)
	
	gui.Title.BackgroundColor3 = Color3.new(1, 1, 1)
	task.wait(0.25)
	tweens.Title.Flash:Play()
	gui.Title.ClickDetect.Visible = true
	gui.Title.Prompt.Visible = true
end

function mainMenu()
	local index = math.random(1, #pool)
	gui.MainMenu.Content.Blurb.Text = pool[index]
	table.remove(pool, index)
	
	if #pool == 0 then
		-- refresh blurbs
		pool = table.clone(blurbs)
	end
end

-- Navigations
function start(screen)
	gui.Enabled = true
	plr.PlayerGui.Main.Enabled = false
	gui.Title.Visible = false
	gui.MainMenu.Visible = false
	gui.ModeSelect.Visible = false
	
	if tConnect == nil then
		tConnect = RunService.Heartbeat:Connect(cameraTween)
	end
	
	if screen == "MainMenu" then
		tween(gui.Title, gui.MainMenu, UDim2.fromScale(-1, 0))
	else
		preTitle()
	end
end
script.Start.Event:Connect(start)

gui.Title.ClickDetect.Activated:Connect(function()
	tween(gui.Title, gui.MainMenu, UDim2.fromScale(-1, 0))
	mainMenu()
end)

gui.MainMenu.Content.Options.Play.Activated:Connect(function()
	tween(gui.MainMenu, gui.ModeSelect, UDim2.fromScale(-1, 0))
end)
gui.MainMenu.Content.Options.Back.Activated:Connect(function()
	tween(gui.MainMenu, gui.Title, UDim2.fromScale(1, 0))
end)
gui.MainMenu.Content.Options.Settings.Activated:Connect(function()
	plr.PlayerGui.Menus.Settings.Tween.TweenIn:Fire()
end)
gui.MainMenu.Content.Options.Records.Activated:Connect(function()
	plr.PlayerGui.Menus.Records.Tween.TweenIn:Fire()
end)

gui.ModeSelect.Content.Back.Activated:Connect(function()
	tween(gui.ModeSelect, gui.MainMenu, UDim2.fromScale(1, 0))
	mainMenu()
end)

-- Populations (mode info, etc)
function addMode(id, info)
	local mClone = script.ModeTemplate:Clone()
	mClone.Name = id
	
	mClone.LayoutOrder = info.Order
	mClone.ModeName.Text = info.FullName:upper()
	mClone.Description.Text = info.Description
	mClone.UIGradient.Color = info.Colors.Gradient
	mClone.ModeName.TextColor3 = info.Colors.Heading
	
	mClone.Parent = gui.ModeSelect.Content.Modes
	
	mClone.Activated:Connect(function()
		plr.PlayerGui.Menus.Handler.PreviewMode:Fire(id)
	end)
end

for name, stuff in pairs(gInfo:GetModes()) do
	addMode(name, stuff)
end

rStorage.Events.Gamemodes.Scene.OnClientEvent:Connect(endTitle)