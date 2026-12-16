-- Services
const rStorage = game:GetService("ReplicatedStorage")
const ts = game:GetService("TweenService")
local plr = game:GetService("Players").LocalPlayer

-- Modules
const modeInfo = require(rStorage.Modules.Databases.ModeInfo)
const uiBank = rStorage.UIDatabase
local recordGen = require(rStorage.Modules.RankHandler)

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
local rCache = {
	
}
local lastUpdate = {} -- 10 seconds between refreshes
local db = false

function updateRecords(modeChange, scopeChange)
	if db then
		if modeChange and scopeChange then
			-- Priority refresh
			repeat
				task.wait()
			until not db
		else
			return nil -- No need to refresh
		end
	end
	
	db = true
	
	if modeChange then
		-- Cache in new records if need be
		if rCache[recordView.Mode] == nil then
			rCache[recordView.Mode] = {}
			lastUpdate[recordView.Mode] = 0 -- Instant refresh for NEW mode
		end
	end
	if scopeChange or modeChange then -- Refresh scope
		-- boolean algebra laws my beloved
		if recordView.Scope == "Personal" and rCache[recordView.Mode].Personal == nil then
			rCache[recordView.Mode][recordView.Scope] = rStorage.Events.Datastore.DataRequest:InvokeServer(
				"GetTableValue", "Records", recordView.Mode
			)
		elseif recordView.Scope == "World" then
			if os.clock() - lastUpdate[recordView.Mode] < 10 then
				db = false
				return
			end -- Ratelimit
			
			rCache[recordView.Mode][recordView.Scope] = rStorage.Events.Datastore.DataRequest:InvokeServer(
				"GetRecords", recordView.Mode
			)
		end
		
		-- repopulate list
		if records.Records:FindFirstChild(recordView.Mode) == nil then
			local fr = Instance.new("Frame")
			fr.Size = UDim2.fromScale(1, 0)
			fr.AutomaticSize = Enum.AutomaticSize.Y
			fr.BackgroundTransparency = 1
			fr.Name = recordView.Mode
			local ul = Instance.new("UIListLayout")
			ul.Padding = UDim.new(0, 10)
			ul.Parent = fr
			local uip = Instance.new("UIPadding")
			uip.PaddingTop = UDim.new(0, 20)
			uip.PaddingLeft = UDim.new(0, 20)
			uip.PaddingRight = UDim.new(0, 20)
			uip.PaddingBottom = UDim.new(0, 20)
			uip.Parent = fr
			fr.Parent = records.Records
		end
		for i, v in pairs(records.Records[recordView.Mode]:GetChildren()) do
			if v.ClassName ~= "Frame" then continue end
			if v:GetAttribute("Scope") == recordView.Scope then
				v:Destroy()
			end
		end
		
		if type(rCache[recordView.Mode][recordView.Scope]) == "table" and #rCache[recordView.Mode][recordView.Scope] > 0 then
			for i, v in ipairs(rCache[recordView.Mode][recordView.Scope]) do
				local newRec = recordGen:GenerateRecord(v, i)
				newRec:SetAttribute("Scope", recordView.Scope)
				newRec.Parent = records.Records[recordView.Mode]
			end
		end
	end
	
	-- Make visibility
	if modeChange then
		for i, v in ipairs(records.Records:GetChildren()) do
			if v.ClassName ~= "Frame" then continue end

			v.Visible = (v.Name == recordView.Mode)
		end
		for i, v in ipairs(records.Modes:GetChildren()) do
			if v.ClassName ~= "TextButton" then continue end

			v.BackgroundTransparency = (v.Name == recordView.Mode) and 0 or 0.5
		end
	end
	for i, v in ipairs(records.Records[recordView.Mode]:GetChildren()) do
		if v.ClassName ~= "Frame" then continue end
			
		v.Visible = (v:GetAttribute("Scope") == recordView.Scope)
	end
	
	db = false
end

-- wires
rStorage.Events.Datastore.OnUpdateClient.OnClientEvent:Connect(function(key, tk, v)
	local allPersonal = nil
	if key == nil then
		allPersonal = v.Records
	elseif key == "Records" and tk then
		allPersonal = {[tk] = v}
	end
	
	if type(allPersonal) == "table" then
		for name, value in pairs(allPersonal) do
			rCache[name] = rCache[name] or {}
			rCache[name]["Personal"] = value
		end
	end
end)
for i, v in pairs(modeInfo:GetModes()) do
	local clone = script.ModeHeading:Clone()
	clone.Name = i
	clone.LayoutOrder = v.Order
	clone.Frame.BackgroundColor3 = v.Colors.Heading
	clone.UIGradient.Color = v.Colors.Gradient
	clone.TextLabel.Text = v.FullName
	clone.Parent = records.Modes
	
	clone.Activated:Connect(function()
		task.defer(updateRecords, (i ~= recordView.Mode), false)
		recordView.Mode = i
	end)
end

for i, v in pairs(records.Scope:GetChildren()) do
	if v.ClassName ~= "TextButton" then continue end
	v.Activated:Connect(function()
		task.defer(updateRecords, false, (i ~= recordView.Scope))
		recordView.Scope = v.Name
	end)
end

records.Refresh.Activated:Connect(function()
	updateRecords(false, true)
end)

updateRecords(true, true)