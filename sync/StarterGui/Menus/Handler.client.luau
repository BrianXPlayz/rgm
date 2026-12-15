-- Services
const rStorage = game:GetService("ReplicatedStorage")
const ts = game:GetService("TweenService")
local plr = game:GetService("Players").LocalPlayer

-- Modules
const modeInfo = require(rStorage.Modules.Databases.ModeInfo)
const uiBank = rStorage.UIDatabase

-- Items
local gui = script.Parent
local preview = gui:WaitForChild("ModePreview"):WaitForChild("Content")
local records = gui:WaitForChild("Records"):WaitForChild("Content")
local selectedMode = nil

-- Tweens
local infoIn = TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
local infoOut = TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
local infoPulse = TweenInfo.new(1, Enum.EasingStyle.Quart, Enum.EasingDirection.Out, -1)

local tweens = {
	Preview = {
		Pulse = ts:Create(preview.Play.Pulse, infoPulse, {Size = UDim2.fromScale(1, 1)}),
		In = ts:Create(preview.Parent, infoIn, {Position = UDim2.fromScale(0, 0)}),
		Out = ts:Create(preview.Parent, infoOut, {Position = UDim2.fromScale(1, 0)}),
	}
}
local flags = {}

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
		if cutoffs == places and places > 0 then -- add decimal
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

-- Main functionality
function preMode(mode)
	if flags.Preview == true then return end -- Overlap
	
	local tempInfo = modeInfo:GetMode(mode)
	if not tempInfo then
		return nil
	end
	
	selectedMode = mode
	
	flags.Preview = true
	tweens.Preview.Pulse:Play()
	tweens.Preview.In:Play()
	
	preview.Heading.Text = tempInfo.FullName
	preview.Description.Text = tempInfo.Description
	
	-- Generate a timeline
	for i, v in preview.Timeline.Content:GetChildren() do
		if v.ClassName == "Frame" then
			v:Destroy()
		end
	end
	
	local lastGoal = 0
	local layoutOrder = 0
	for i, v in ipairs(tempInfo.Sections) do
		if v.SectionType and not tempInfo.Sections[i - 1].SectionType then
			local divider = uiBank.RushDivider:Clone()
			divider.LayoutOrder = layoutOrder
			divider.Parent = preview.Timeline.Content
			layoutOrder += 1
		end
		
		local section = uiBank.SectionPrev:Clone()
		section.Name = tostring(i)
		section.LayoutOrder = layoutOrder
		
		section.Cool.Visible = (v.Cool ~= nil)
		section.Stale.Visible = (v.Stale ~= nil)
		section.Limit.Visible = (v.Limit ~= nil)
		section.Rush.Visible = (v.SectionType == "Rush")
		section.Info.Goal.Text = "<b>"..format_int(lastGoal, 2).."</b><font size='50'>GW</font>"
		
		if v.Cool then
			section.Cool.Text = "<b>COOL</b>: "..formatTime(v.Cool)
		end
		if v.Stale then
			section.Stale.Text = "<b>STALE</b>: "..formatTime(v.Stale)
		end
		if v.Limit then
			if v.Survival then
				section.Limit.Text = "<b>SURVIVE</b> "..formatTime(v.Limit).." TO ADVANCE"
				section.Description.Text = string.format(
					"Survive the time limit, or generate <b>%*</b> GW of additional power, to advance.",
					format_int((v.Goal or lastGoal) - lastGoal, 2)
				)
				section.Info.Icon.BackgroundColor3 = Color3.new(1, 1, 0)
			else
				section.Limit.Text = "<b>LIMIT</b>: "..formatTime(v.Limit)
				section.Description.Text = string.format(
					"Generate <b>%*</b> GW of additional power in %*.",
					format_int((v.Goal or lastGoal) - lastGoal, 2),
					formatTime(v.Limit)
				)
				section.Info.Icon.BackgroundColor3 = Color3.new(1, 0, 0)
			end
		else
			section.Description.Text = string.format(
				"Generate <b>%*</b> GW of additional power.",
				format_int((v.Goal or lastGoal) - lastGoal, 2)
			)
		end
		
		if v.SectionType == "InfinityWar" then
			section.Description.Text = "See it for yourself."
			section.Info.Icon.BackgroundColor3 = Color3.new(0.5, 0, 1)
		end
		
		section.Parent = preview.Timeline.Content
		
		if v.Goal then
			lastGoal = v.Goal
		end
		
		layoutOrder += 1
	end
	
	local lClone = uiBank.SectionPrev:Clone()
	lClone.Name = "Goal"
	lClone.Info.Icon.BackgroundColor3 = Color3.new(0, 1, 1)
	lClone.LayoutOrder = 999
	lClone.Info.Goal.Text = "<b>"..format_int(lastGoal, 2).."</b><font size='50'>GW</font>"
	lClone.Description.Text = "The reactor shuts down and your shift ends in a success!"
	
	lClone.Parent = preview.Timeline.Content
	-- WIP: preferences (once I actually get to them)
end

function undoMode()
	if flags.Preview == false then return end -- Overlap
	
	flags.Preview = false
	tweens.Preview.Out:Play()
end

function playMode()
	if flags.Preview == false then return end
	
	rStorage.Events.Gamemodes.StartRequest:FireServer(selectedMode)
	undoMode()
end

-- Connections
script.PreviewMode.Event:Connect(preMode)
preview.Back.Activated:Connect(undoMode)
preview.Play.Button.Activated:Connect(playMode)

-- RECORD HANDLING
local recordView = {
	Mode = "Standard",
	Scope = "Personal"
}

function updateRecords(modeChange, scopeChange)
	
end

-- wires
for i, v in pairs(modeInfo:GetModes()) do
	local clone = script.ModeHeading:Clone()
	clone.Name = i
	clone.LayoutOrder = v.Order
	clone.Frame.BackgroundColor3 = v.Colors.Heading
	clone.UIGradient.Color = v.Colors.Gradient
	clone.TextLabel.Text = v.FullName
	clone.Parent = records.Modes
	
	clone.Activated:Connect(function()
		recordView.Mode = i
		updateRecords(true)
	end)
end

for i, v in pairs(records.Scope:GetChildren()) do
	if v.ClassName ~= "TextButton" then return end
	v.Activated:Connect(function()
		recordView.Scope = v.Name
		updateRecords(false, true)
	end)
end