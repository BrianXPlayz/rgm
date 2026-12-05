local module = {}
local folder = game.Workspace:WaitForChild("StatusScreens")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local cStats = ServerStorage.CoreStats
local dStats = ReplicatedStorage.DisasterValues
local lasers = ServerStorage:WaitForChild("LaserStats")
local cPanel = game.Workspace:WaitForChild("PrimaryInfoBoard")

local mode = "Normal"
local submode = ""
local screens = {}
local tipFrames = {}
local crScreens = {
	cPanel:WaitForChild("MainScreen"),
	cPanel:WaitForChild("FuelScreen"),
	cPanel:WaitForChild("PowerScreen")
}
local modes = {
	"Normal",
	"Emergency",
	"Final"
}
local submodes = {
	"Explosion",
	"OverloadShut",
	"Phase1",
	"Phase2Shut"
}
local overlays = {
	"Offline",
	"OSReboot",
	"Saved",
	"ESDS",
	"ShutdownPrep"
}

local statColors = {
	UNSAFE = Color3.new(1, 1, 0),
	OPEN = Color3.new(0, 1, 0),
	LOCKED = Color3.new(0.392157, 0, 0),
}

local currentTip = ""
local tips = {
	"If the facility rating plunges down too far, OSHA will raid the facility.",
	"When shutting down the Reactor, pray to RNGesus.",
	"You can startup the Reactor in the Control Room.",
	"BCEGC is no ordinary core game. Be prepared for the hellhole.",
	"Startup does have a failure chance. Keep watch on it.",
	"Please try not to die, it costs a lot to rewind you!",
	"Don't take this game seriously. Please.",
	"S, P, and X ranks all grant double rewards: get one with a shutdown for x3 rewards!",
	"You have limited resets in disasters. Get a loadout with movement options!",
	"After using your last stable Rewind, you get one last reset. However, using it gives a bad ending, which doesn't contribute to anything.",
	"If you whiff a parry, you'll have a cooldown before you can use your next one.",
	"Blue flashes can either be parried or dodged, but purple ones can only be parried and red ones can only be dodged.",
	"Sparkle-shaped flashes can only be interrupted once the attack lands; diamond-shaped flashes can be intercepted anytime until used.",
	"When an enemy emits a green flash, parry it to inflict Guard Break!",
	"Moriya Shrine supporters have a different arsenal than BCI personnel. They don't parry with Sugarcoaters, so be careful: anything can happen!",
	"Customize your Sugarcoater and Kicks at the Evening Star Self-Defense Station on Floor -2!",
	"Every lap you complete seals off a few Lap Portals. On the Final Lap, only the surface is accessible!",
	"Your final time for a disaster is counted the moment you enter an escape method. Lap times end when you enter the Lap Portal.",
	"Getting a shutdown can also end a lap. S ranks become S*, P ranks become P*, etc. This is worth more than normal escapes!"
}

-- Formatting/helper functions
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

-- Updaters
function update()
	-- Change all screens to update
	-- If you're looking for shutdown information, that is handled separately in the Shutdown module.
	-- (in Modules.Reactor)
	for i = 1, #screens do
		if screens[i]:FindFirstChild("Display") == nil then
			continue
		end
		if screens[i].Display:FindFirstChild("Display") == nil then
			continue
		end
		
		local display = screens[i].Display.Display
		
		-- Show only the appropriate screen
		for i, v in ipairs(display:GetChildren()) do
			if v.ClassName == "Frame" then
				v.Visible = (mode == v.Name) -- Shortcut
			end
		end
		-- Add to tip updater?
		if display:FindFirstChild("Normal") then
			if display.Normal:FindFirstChild("Tip") and display.Normal.Tip.ClassName == "Frame" then
				if tipFrames[display.Normal.Tip] == nil then
					tipFrames[display.Normal.Tip] = true
				end
			end
		end
		display = display:FindFirstChild(mode)
		
		if screens[i].Name == "FacilityStatus" then
			if mode == "Normal" then
				-- Normal updates
				display.ReacStats.Shield.Text = tostring(math.ceil(cStats.Integrity.Value)).."%"
				display.ReacStats.Status.Text = string.upper(cStats.Status.Value)
				display.ReacStats.StatusOverview.Text = cPanel.MainScreen.Display.Normal.Msg.TextLabel.Text
				display.ReacStats.Temp.Value.Text = format_int(math.round(cStats.Temp.Value))
				display.ReacStats.Change.Text = format_int(cStats.ChangeRate.Value, 2).."/s"
				if cStats.ChangeRate.Value > 0 then -- Add the plus sign
					display.ReacStats.Change.Text = "+"..display.ReacStats.Change.Text
				end
			elseif mode == "Emergency" then
				-- Panel updates
				for name, value in ipairs(dStats.Panels:GetChildren()) do
					if value.Value >= dStats.ActivationThreshold.Value then -- Activated!
						display.PanelStatuses[value.Name].BackgroundColor3 = Color3.new(0, 1, 0)
						display.PanelStatuses[value.Name].Activations.Text = "✓"
					else
						display.PanelStatuses[value.Name].BackgroundColor3 = Color3.new(1, 1, 1)
						display.PanelStatuses[value.Name].Activations.Text = tostring(value.Value).."/"..tostring(dStats.ActivationThreshold.Value)
					end
				end
				-- Set shutdown and escape bar sizes
				display.Activation.Total.Text = "<b>"..tostring(dStats.PanelsActive.Value).."</b>/"..tostring(dStats.EscapePanels.Value).." ACTIVATED"
				display.Activation.Shutdown.Visible = (dStats.ShutdownWindow.Value > 0)
				display.Activation.Shutdown.Size = UDim2.new(
					dStats.ShutdownPanels.Value / 6,
					0, 1, 0
				)
				display.Activation.Escape.Position = UDim2.new(
					dStats.ShutdownPanels.Value / 6,
					0, 0, 0
				)
				display.Activation.Escape.Size = UDim2.new(
					(dStats.EscapePanels.Value - dStats.ShutdownPanels.Value) / 6,
					0, 1, 0
				)
				if dStats.PanelsActive.Value >= dStats.EscapePanels.Value then
					display.Activation.Bar.BackgroundColor3 = Color3.new(0, 1, 1)
				elseif dStats.PanelsActive.Value >= dStats.ShutdownPanels.Value then
					display.Activation.Bar.BackgroundColor3 = Color3.new(1, 1, 0)
				else
					display.Activation.Bar.BackgroundColor3 = Color3.new(1, 0, 0)
				end
				display.Activation.Bar.Size = UDim2.new(dStats.PanelsActive.Value / 6, 0, 1, 0)
			end
		elseif screens[i].Name == "RouteStatus" then -- route stuff
			-- set route escape info
			if mode == "Emergency" then
				if display:FindFirstChild("BunkerStatus") then
					if dStats.EscapeInfo.BunkerSafe.Value then
						display.BunkerStatus.Text = "BUNKER SAFE"
						display.BunkerStatus.TextColor3 = Color3.new(0, 1, 0)
					else
						display.BunkerStatus.Text = "ONLY HYPERLOOPS SAFE"
						display.BunkerStatus.TextColor3 = Color3.new(1, 1, 0)
					end
				end
				if display:FindFirstChild("HyperloopStatus") then
					if dStats.EscapeInfo.HyperloopsAvailable.Value then
						display.HyperloopStatus.Text = "HYPERLOOPS AVAILABLE"
						display.HyperloopStatus.TextColor3 = Color3.new(0, 1, 0)
					else
						display.HyperloopStatus.Text = "HYPERLOOPS GONE :SOB:"
						display.HyperloopStatus.TextColor3 = Color3.new(1, 0, 0)
					end
				end
			end
		end
		
		if i % 5 == 0 then
			task.wait()
		end
	end
	for i = 1, #crScreens do
		if crScreens[i]:FindFirstChild("Display") == nil then
			continue
		end

		local display = crScreens[i].Display

		-- Show only the appropriate screen
		for i, v in ipairs(display:GetChildren()) do
			if v.ClassName == "Frame" and table.find(overlays, v.Name) == nil then
				v.Visible = (mode == v.Name) -- Shortcut
			end
		end
	end
end

function timerUpdate() -- Only timer-related elements
	-- Change all screens to update
	for i = 1, #screens do
		if screens[i]:FindFirstChild("Display") == nil then
			continue
		end
		if screens[i].Display:FindFirstChild("Display") == nil then
			continue
		end

		local display = screens[i].Display.Display:FindFirstChild(mode)
		if screens[i].Name == "FacilityStatus" then -- facility stuff
			if mode == "Emergency" then -- E-screen update
				-- Lockdown time
				if submode == "" then -- Error prevention
					continue
				end

				-- Set to submode
				for i, v in ipairs(display.TimerInfo:GetChildren()) do
					if v.ClassName == "Frame" then
						v.Visible = (submode == v.Name) -- Shortcut
					end
				end
				display = display.TimerInfo:FindFirstChild(submode)
				-- Set timers
				if display:FindFirstChild("Timer") then
					display.Timer.Text = formatTime(dStats.Timer.Value)
					display.Progress.Bar.Size = UDim2.new((dStats.Timer.Value / (dStats.TotalTime.Value - dStats.TotalShutTime.Value)), 0, 1, 0)
				end
				if display:FindFirstChild("ShutTimer") then
					display.ShutTimer.Text = formatTime(dStats.ShutdownWindow.Value)
					display.Progress.Bar.Size = UDim2.new((dStats.ShutdownWindow.Value / dStats.TotalShutTime.Value), 0, 1, 0)
				end
				if display:FindFirstChild("CoreTemp") then
					display.CoreTemp.Text = format_int(math.floor(cStats.Temp.Value))
				end
				if display:FindFirstChild("MaxTemp") then
					display.MaxTemp.Text = "/"..format_int(math.floor(dStats.TempThreshold.Value))
				end
				-- Spec. updates
				if submode == "OverloadShut" then -- Core HP

				elseif submode == "Phase2Shut" then -- Target User HP

				end
			elseif mode == "Final" then
				if display:FindFirstChild("Countdown") then
					display.Countdown.Text = tostring(math.ceil(dStats.Timer.Value))
				end
			else -- Only needed for those times
				continue
			end
		elseif screens[i].Name == "RouteStatus" then -- route stuff
			if mode == "Emergency" then -- E-screen update
				-- Set timers
				if display:FindFirstChild("LockdownTimer") then
					display.LockdownTimer.Text = formatTime(dStats.LockdownWindow.Value)
				end
				if display:FindFirstChild("HyperloopTimer") then
					display.HyperloopTimer.Text = formatTime(dStats.LockdownWindow.Value - 10)
				end
			else
				continue
			end
		end
	end
	-- Do the same with status screens
	for i = 1, #crScreens do
		if crScreens[i]:FindFirstChild("Display") == nil then
			continue
		end

		local display = crScreens[i].Display:FindFirstChild(mode)
		if mode == "Emergency" then
			if submode == "" or display == nil or display:FindFirstChild("TimerInfo") == nil then -- Error prevention
				continue
			end
			-- Set to submode
			for i, v in ipairs(display.TimerInfo:GetChildren()) do
				if v.ClassName == "Frame" then
					v.Visible = (submode == v.Name) -- Shortcut
				end
			end
			display = display.TimerInfo:FindFirstChild(submode)

			-- Set timers
			if display:FindFirstChild("Timer") then
				display.Timer.Text = formatTime(dStats.Timer.Value)
				display.Progress.Bar.Size = UDim2.new((dStats.Timer.Value / (dStats.TotalTime.Value - dStats.TotalShutTime.Value)), 0, 1, 0)
			end
			if display:FindFirstChild("ShutTimer") then
				display.ShutTimer.Text = formatTime(dStats.ShutdownWindow.Value)
				display.Progress.Bar.Size = UDim2.new((dStats.ShutdownWindow.Value / dStats.TotalShutTime.Value), 0, 1, 0)
			end
			if display:FindFirstChild("CoreTemp") then
				display.CoreTemp.Text = format_int(math.floor(cStats.Temp.Value))
			end
			if display:FindFirstChild("MaxTemp") then
				display.MaxTemp.Text = "/"..format_int(math.floor(dStats.TempThreshold.Value))
			end
			-- Set panel info
			if display:FindFirstChild("ShutdownPanels") then
				display.ShutdownPanels.Text = tostring(dStats.PanelsActive.Value).."/"..tostring(dStats.ShutdownPanels.Value)
			end
			if display:FindFirstChild("Panels") then
				display.Panels.Text = tostring(dStats.PanelsActive.Value).."/"..tostring(dStats.EscapePanels.Value)
			end
			if display:FindFirstChild("ShutdownPace") then
				display.ShutdownPace.Text = formatTime(dStats.ShutdownWindow.Value / math.max(dStats.ShutdownPanels.Value - dStats.PanelsActive.Value, 1))
			end
			if display:FindFirstChild("Pace") then
				display.Pace.Text = formatTime(dStats.LockdownWindow.Value / math.max(dStats.EscapePanels.Value - dStats.PanelsActive.Value, 1))
			end
			-- Set disaster warnings
			if display:FindFirstChild("WarningB") then
				display.WarningB.Text = "EMERGENCY STATUS: "..string.upper(cStats.Status.Value)
			end
			-- SL Integrity
			if display:FindFirstChild("SLStatus") then
				for i = 1, 2 do -- SL screens
					local folder = lasers:FindFirstChild("SL"..tostring(i))
					if folder == nil then
						continue
					end

					if folder.Integrity.Value == 100 then -- No issues
						display.SLStatus[folder.Name].Status.Text = "NO FAULTS"
						display.SLStatus[folder.Name].Status.TextColor3 = Color3.new(0, 1, 0)
						display.SLStatus[folder.Name].Laser.ImageColor3 = Color3.new(0, 1, 0)
					elseif folder.Integrity.Value > 30 then
						display.SLStatus[folder.Name].Status.Text = "DAMAGED ("..format_int(folder.Integrity.Value, 0).."%)"
						display.SLStatus[folder.Name].Status.TextColor3 = Color3.new(1, 1, 0)
						display.SLStatus[folder.Name].Laser.ImageColor3 = Color3.new(1, 1, 0)
					elseif folder.Integrity.Value > 0 then
						display.SLStatus[folder.Name].Status.Text = "SEVERE DMG ("..format_int(folder.Integrity.Value, 0).."%)"
						display.SLStatus[folder.Name].Status.TextColor3 = Color3.new(1, 0.5, 0)
						display.SLStatus[folder.Name].Laser.ImageColor3 = Color3.new(1, 0.5, 0)
					else
						display.SLStatus[folder.Name].Status.Text = "ded"
						display.SLStatus[folder.Name].Status.TextColor3 = Color3.new(1, 0, 0)
						display.SLStatus[folder.Name].Laser.ImageColor3 = Color3.new(1, 0, 0)
					end
				end
			end
			-- Buying time
			if display:FindFirstChild("Step") then
				display.Step.Text = dStats.BuyTime.Task.Value
			end
			if display:FindFirstChild("TimeSaved") then
				display.TimeSaved.Text = formatTime(dStats.BuyTime.TimeSaved.Value)
			end
			if display:FindFirstChild("TotalSavable") then
				display.TotalSavable.Text = "/"..formatTime(dStats.BuyTime.TotalSavable.Value)
			end
			
			-- Spec. updates
			if submode == "OverloadShut" then -- Core HP

			elseif submode == "Phase2Shut" then -- Target User HP

			end
		elseif mode == "Final" then
			if display:FindFirstChild("Countdown") then
				display.Countdown.Text = tostring(math.ceil(dStats.Timer.Value))
			end
		elseif mode == "" then -- Disable screens
			--for i, v in ipairs(display:GetChildren()) do
			--	if v.ClassName == "Frame" then
			--		v.Visible = false
			--	end
			--end
		end
	end
	for i, panel in ipairs(game.Workspace.EPanels:GetChildren()) do
		if mode == "Final" then
			if panel.Panel.SurfaceGui.Final:FindFirstChild("Countdown") then
				panel.Panel.SurfaceGui.Final.Countdown.Text = tostring(math.ceil(dStats.Timer.Value))
			end
			if panel.AltBag.Screen.SurfaceGui.Final:FindFirstChild("Countdown") then
				panel.AltBag.Screen.SurfaceGui.Final.Countdown.Text = tostring(math.ceil(dStats.Timer.Value))
			end
		end
	end
end

function tipsUpdate()
	local crs = {}
	
	while true do
		local index = -1
		repeat
			index = math.random(1, #tips)
		until tips[index] ~= currentTip
		currentTip = tips[index]
		
		for i, v in pairs(tipFrames) do
			i.ActualTip.Text = currentTip
			i.Heading.Text = "Friendly Reminder (15)"
			local cr = task.spawn(function()
				for count = 1, 15 do
					i.Heading.Text = string.format("Friendly Reminder (%*)", (16 - count))
					task.wait(1)
				end
			end)
			table.insert(crs, cr)
		end
		
		task.wait(15)
		for i = 1, #crs do
			task.cancel(crs[i])
		end
		crs = {}
	end
end

function module.ToggleOverlay(overlay, state)
	-- Change all screens to update
	for i = 1, #screens do
		if screens[i]:FindFirstChild("Display") == nil then
			continue
		end
		if screens[i].Display:FindFirstChild("Display") == nil then
			continue
		end

		local display = screens[i].Display.Display
		if display:FindFirstChild(overlay) then
			display[overlay].Visible = state
		end

		if i % 5 == 0 then
			task.wait()
		end
	end
	-- Do the same with status screens
	for i = 1, #crScreens do
		if crScreens[i]:FindFirstChild("Display") == nil then
			continue
		end

		local display = crScreens[i].Display
		if display:FindFirstChild(overlay) then
			display[overlay].Visible = state
		end
	end
end

-- Module functions
function module:ChangeMode(target, sTarget)
	if table.find(modes, target) then
		mode = target
	else
		mode = ""
	end
	
	if table.find(submodes, sTarget) and mode == "Emergency" then
		submode = sTarget
		timerUpdate()
	else
		submode = ""
	end
	
	update()
end


-- Update connections
local ch = folder:GetChildren()
for i = 1, #ch do
	table.insert(screens, ch[i])
end
folder.ChildAdded:Connect(function(child)
	table.insert(screens, child)
end)

ch = cStats:GetChildren()
for i = 1, #ch do
	ch[i].Changed:Connect(update)
end
cStats.ChildAdded:Connect(function(child)
	child.Changed:Connect(update)
end)

ch = dStats:GetDescendants()
for i = 1, #ch do
	if ch[i].Name == "Timer" then
		ch[i].Changed:Connect(timerUpdate)
	else
		ch[i].Changed:Connect(update)
	end
end
dStats.DescendantAdded:Connect(function(child)
	if child.Name == "Timer" then
		child.Changed:Connect(timerUpdate)
	else
		child.Changed:Connect(update)
	end
end)

update()
timerUpdate()
task.spawn(tipsUpdate)

-- Update kiosks?


return module