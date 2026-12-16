local plr = game:GetService("Players").LocalPlayer

-- Services
const rStorage = game:GetService("ReplicatedStorage")
const Events = rStorage:WaitForChild("Events")
const Modules = rStorage:WaitForChild("Modules")
const ts = game:GetService("TweenService")

-- Modules
local ranks = require(Modules.RankHandler)
local modes = require(Modules.Databases.ModeInfo)
local uiBank = rStorage.UIDatabase

-- Frames
local frame = script.Parent:WaitForChild("Frame")
local rFrame = script.Parent.Frame:WaitForChild("Rank"):WaitForChild("Content")

local storedRes = nil
local storedPlace = nil

-- Tweens
local infoIn = TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
local infoOut = TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
local tweens = {
	Frame = {
		In = ts:Create(frame, infoIn, {Position = UDim2.fromScale(0, 0)}),
		Out = ts:Create(frame, infoIn, {Position = UDim2.fromScale(1, 0)}),
	},
	Content = {
		In = ts:Create(frame.Content, infoIn, {Position = UDim2.fromScale(0.5, 0.5)})
	},
	Rank = {
		In = ts:Create(rFrame, infoIn, {Position = UDim2.fromScale(1, 0.75), AnchorPoint = Vector2.new(1, 0)}),
		
		Heading = ts:Create(rFrame.Heading, infoOut, {TextTransparency = 0, TextStrokeTransparency = 0, Size = UDim2.new(0, 0, 0.3, 0)}),
		Points = ts:Create(rFrame.Points, infoOut, {TextTransparency = 0, TextStrokeTransparency = 0, Size = UDim2.new(0, 0, 0.2, 0)}),
		Value = ts:Create(rFrame.Value, infoOut, {TextTransparency = 0, TextStrokeTransparency = 0, Size = UDim2.new(0, 0, 0.5, 0)}),
	}
}

-- Values
local showing = false
const deathBlurbs = {
	Placeholder = "Player knocked out in action",
	Reactor = "Reactor exploded",
	Torikan = "Time limit led to passive overload on expiry"
}
const sTypes = {
	LimitedRush = "LIMITED RUSH",
	PowerlessRush = "POWERLESS RUSH",
	InfinityWar = "INFINITY WAR"
}

function tweenIn()
	tweens.Frame.Out:Cancel()
	tweens.Frame.In:Play()
end

function tweenOut()
	showing = false
	tweens.Frame.In:Cancel()
	tweens.Frame.Out:Play()
end

plr:WaitForChild("InRun").Changed:Connect(function()
	if plr.InRun.Value == true then -- Old result
		tweenOut()
		frame.Visible = false
	end
end)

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

-- Main functionality
function reset()
	frame.Position = UDim2.fromScale(1, 0)
	frame.Content.Position = UDim2.fromScale(1.5, 0.5)
	rFrame.Position = UDim2.fromScale(0.5, 0.5)
	rFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	rFrame.Heading.TextTransparency = 1
	rFrame.Points.TextTransparency = 1
	rFrame.Value.TextTransparency = 1
	rFrame.Heading.TextStrokeTransparency = 1
	rFrame.Points.TextStrokeTransparency = 1
	rFrame.Value.TextStrokeTransparency = 1
	rFrame.Heading.Size = UDim2.fromScale(0, 0.6)
	rFrame.Points.Size = UDim2.fromScale(0, 0.4)
	rFrame.Value.Size = UDim2.fromScale(0, 1)
end

function storeRes(obj, effects)
	storedRes = obj
	storedPlace = effects
end

function showRes()
	if showing then return nil end
	if not storedRes then return nil end
	
	showing = true
	
	-- Clear everything
	reset()
	plr.PlayerGui.Main.Enabled = false
	frame.Visible = true
	
	-- Set values
	frame.Content.Mode.Text = storedRes.Gamemode
	rFrame.Value.Text = storedRes.Rank
	rFrame.Points.Text = format_int(storedRes.RankPoints, 2).." RP"
	frame.Content.FinalStats.Time.Value.Text = formatTime(storedRes.TotalTime)
	frame.Content.FinalStats.Power.Value.Text = format_int(storedRes.Power, 2).."GW"
	
	-- Section stats
	for i, v in ipairs(frame.Content.Timeline.Content:GetChildren()) do
		if v.ClassName == "Frame" then
			v:Destroy()
		end
	end
	
	frame.Content.Rankings.Visible = (storedPlace ~= nil)
	if storedPlace then
		frame.Content.Rankings.Personal.Value.Text = storedPlace.PersonalRank and "#"..tostring(storedPlace.PersonalRank) or "--"
		frame.Content.Rankings.World.Value.Text = storedPlace.WorldRank and "#"..tostring(storedPlace.WorldRank) or "--"
	end
	
	local mInfo = modes:GetMode(storedRes.Gamemode)
	local lastGoal = 0
	local layoutOrder = 0
	for i, v in ipairs(storedRes.Stats) do
		if mInfo.Sections[i].SectionType and not mInfo.Sections[i - 1].SectionType then
			local divider = uiBank.RushDivider:Clone()
			divider.LayoutOrder = layoutOrder
			divider.Parent = frame.Content.Timeline.Content
			layoutOrder += 1
		end
		
		local section = uiBank.SectionPrev:Clone()
		section.Name = tostring(i)
		section.LayoutOrder = layoutOrder

		section.Cool.Visible = (v.Cool == true)
		section.Stale.Visible = (v.Stale == true)
		section.Limit.Visible = true
		
		section.Rush.Visible = (mInfo.Sections[i].SectionType ~= nil)
		if mInfo.Sections[i].SectionType == "Rush" then
			section.Rush.Text = sTypes[storedRes.RushVariant]
		elseif mInfo.Sections[i].SectionType then
			section.Rush.Text = sTypes[mInfo.Sections[i].SectionType]
		end
		
		section.Info.Goal.Text = "<b>"..format_int(lastGoal, 2).."</b><font size='50'>GW</font>"
		
		if v.Survival then
			section.Info.Icon.BackgroundColor3 = Color3.new(1, 1, 0)
			if v.Cool then
				section.Cool.Text = "<b>COOL!</b>"
				section.Info.Icon.BackgroundColor3 = Color3.new(0, 1, 0)
			elseif v.Stale then
				section.Stale.Text = "<b>STALE...</b>"
				section.Info.Icon.BackgroundColor3 = Color3.new(1, 0, 0)
			end
			section.Description.Visible = false
		else
			section.Info.Icon.BackgroundColor3 = Color3.new(0.5, 0.5, 0.5)
			section.Description.Text = deathBlurbs[storedRes.CrashReason] or deathBlurbs.Placeholder
		end
		
		section.Limit.Text = string.format(
			"<b>%*</b>%*",
			(type(v.Time) == "number" and formatTime(v.Time) or "-:--.---"),
			(mInfo.Sections[i].Limit and " / "..formatTime(mInfo.Sections[i].Limit)) or ""
		)
		
		if mInfo.Sections[i].SectionType == "InfinityWar" then
			section.Description.Visible = true
			section.Info.Icon.BackgroundColor3 = Color3.new(0.5, 0, 1)
			if v.Survival then
				section.Description.Text = "SURVIVED"
			end
		end
		
		section.Parent = frame.Content.Timeline.Content
		
		if not v.Survival or i == storedRes.Section then
			if i == #mInfo.Sections and v.Survival then
				local final = uiBank.SectionPrev:Clone()
				final.LayoutOrder = 999
				final.Info.Icon.BackgroundColor3 = Color3.new(0, 1, 1)
				final.Info.Goal.Text = "<b>Run Complete!</b>"
				final.Description.Text = "You survived!"
				final.Parent = frame.Content.Timeline.Content
			elseif storedRes.CrashReason == "Torikan" then
				section.Description.Visible = true
				section.Description.Text = deathBlurbs.Torikan
			end
			break
		end
		if mInfo.Sections[i].Goal then
			lastGoal = mInfo.Sections[i].Goal
		end
		
		layoutOrder += 1
	end
	
	-- YOU AER
	tweenIn()
	tweens.Rank.Heading:Play()
	task.wait(0.5)
	-- FIRED
	tweens.Rank.Points:Play()
	tweens.Rank.Value:Play()
	task.wait(2)
	tweens.Content.In:Play()
	tweens.Rank.In:Play()
end

Events:WaitForChild("Gamemodes"):WaitForChild("ShowResult").OnClientEvent:Connect(storeRes)
script.ShowResult.Event:Connect(showRes)

frame.Content.Continue.Activated:Connect(function()
	tweenOut()
	plr.PlayerGui.Death.DeathManager.Fadeout:Fire()
	plr.PlayerGui.TitleScreen.TitleManager.Start:Fire("MainMenu")
end)
frame.Content.Restart.Activated:Connect(function()
	Events.Gamemodes.RestartRequest:FireServer()
end)