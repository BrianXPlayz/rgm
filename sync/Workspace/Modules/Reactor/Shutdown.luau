--[[

	Shutdown System.
	- Brian
	
	This is gonna be pretty tough to script, given the
	MORBILLION times this can be triggered, but...
	I think we got this lol
	
--]]

local ts = game:GetService("TweenService")
local Audio = workspace.Audio
local sScriptService = game:GetService("ServerScriptService")
local modules = sScriptService:WaitForChild("Modules")
local rStorage = game:GetService("ReplicatedStorage")
local sStorage = game:GetService("ServerStorage")
local dValues = rStorage.DisasterValues
local cStats = sStorage:WaitForChild("CoreStats")
local liquids = sStorage:WaitForChild("Liquids")
local lasers = sStorage:WaitForChild("LaserStats")
local core = game.Workspace:WaitForChild("ReactorCore")

local PioTween = require(modules.PioTween)
local alarms = require(modules.Alarm)
local Announcements = require(modules.Announcements)
local annunciators = script.Parent.Annunciators
local lights = require(modules.Lights)
local hazards = require(modules.HazardManager)
local shake = require(rStorage.Modules.CamShake)
local Music = require(modules.Music)
local thermals = require(modules.Reactor.ChangeThermals)
local panels = require(modules.Panels)
local screenModule = require(modules.StatusScreens)
local regenScript = require(modules.Reactor.Regen)
local startstatus = game.Workspace.ReactorLogs.SurfaceGui.StartStatus
local dTracker = require(sScriptService.PerformanceTrackers.Scorer)
local logs = require(script.Parent.Logs)

local db = false
local cycling = false
local buttonsEnabled = false
local mode = "Normal"
local shutTask = ""
local chimelength = Audio.LoudspeakerRoot.AnnouncementChime.TimeLength

-- Failure factors
local usedLiquid = 0
local usedShield = 0
local mlEffect = 0
local slEffect = 0
local targetTemp = 22
local stabChance = 100
local successChance = 0
local eBrakeTime = math.huge
local shutTime = math.huge

-- Important models
local gunHolder = game.Workspace:WaitForChild("ShutdownHolder")
local shutDoor = game.Workspace:WaitForChild("ShutdownDoor")
local shutScreen = game.Workspace:WaitForChild("ShutdownDisplay")
local shutPanel = game.Workspace:WaitForChild("ControlPanels"):WaitForChild("Shutdown"):WaitForChild("VerifyPanel")
local laserScreen = shutPanel:WaitForChild("Lasers"):WaitForChild("StatusBoard"):WaitForChild("SurfaceGui"):WaitForChild("Frame")
local hydraulicScreen = shutPanel:WaitForChild("Hydraulics"):WaitForChild("StatusBoard"):WaitForChild("SurfaceGui"):WaitForChild("Frame")
local gun = gunHolder:WaitForChild("ShutdownGun")
local piston = gunHolder:WaitForChild("Piston")
local targets = gunHolder:WaitForChild("Targets")
local shutBoard = shutPanel:WaitForChild("ShutdownButton"):WaitForChild("StatusBoard"):WaitForChild("SurfaceGui")
local cItems = rStorage:WaitForChild("CombatItems") -- For the laser ammo
local shutPipes = game.Workspace:WaitForChild("ShutdownPipes")
local shutObby = game.Workspace:WaitForChild("ShutdownObstacleCourse")

local buttonStatuses = { -- All button info
	Piston = {
		Object = shutPanel.Hydraulics.Piston,
		Type = "Switch",
		Active = false
	},
	Pumps = {
		Object = shutPanel.Hydraulics.Pumps,
		Type = "Switch",
		Active = false
	},
	DisableBrake = {
		Object = shutPanel.Hydraulics.DisableBrake,
		Type = "Lever",
		Active = false,
		Prerequisites = {"Piston", "Pumps"}
	},
	ML1 = {
		Object = shutPanel.Lasers.ML1,
		Type = "Switch",
		Active = false
	},
	ML2 = {
		Object = shutPanel.Lasers.ML2,
		Type = "Switch",
		Active = false
	},
	SL1 = {
		Object = shutPanel.Lasers.SL1,
		Type = "Switch",
		Active = false
	},
	SL2 = {
		Object = shutPanel.Lasers.SL2,
		Type = "Switch",
		Active = false
	},
	Boost = {
		Object = shutPanel.Lasers.Boost,
		Type = "Lever",
		Active = false,
		Prerequisites = {"ML1", "ML2", "SL1", "SL2"}
	},
}
local obbyTweens = {
	On = ts:Create(shutObby.Origin, TweenInfo.new(1, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
		{CFrame = CFrame.new(342.75, 77.9, 278.5)}),
	Off = ts:Create(shutObby.Origin, TweenInfo.new(1, Enum.EasingStyle.Quart, Enum.EasingDirection.In),
		{CFrame = CFrame.new(342.75, 40, 278.5)})
}

function togglePipe(obj, state)
	for i, burst in ipairs(obj:GetChildren()) do
		if burst.Name ~= "Burst" or burst:WaitForChild("Emitter", 20) == nil then
			continue
		end
		
		-- Toggle ON/OFF depending on state
		if state then
			burst.Decal.Transparency = 0
			burst.Emitter.ParticleEmitter.Enabled = true
			local hitbox = cItems.Hitbox:Clone()
			hitbox.CFrame = burst.Emitter.CFrame * CFrame.new(-0.5 * burst:GetAttribute("Distance"), 0, 0)
			hitbox.Shape = Enum.PartType.Cylinder
			hitbox.Size = Vector3.new(
				burst:GetAttribute("Distance"),
				burst.Emitter.Size.Y,
				burst.Emitter.Size.Z
			)
			hitbox:SetAttribute("Damage", 5)
			hitbox:SetAttribute("Debounce", 1/10)
			hitbox:SetAttribute("Uses", 99999)
			hitbox:SetAttribute("Knockback", 0)
			hitbox:SetAttribute("Parryable", false)
			hitbox.Owner.Value = burst
			hitbox.Parent = game.Workspace
			if string.sub(obj.Name, 1, 4) == "Cool" then
				hitbox.SetEffects:Fire({{"Freeze", 3, 2}})
				hitbox.Color = Color3.new(0, 0.5, 1)
			else
				hitbox.SetEffects:Fire({{"Burn", 5, 5}})
				hitbox.Color = Color3.new(1, 0.5, 0)
			end
			if burst:FindFirstChild("Sound") then
				burst.Sound:Play()
			end
			hitbox.Transparency = 0.75
		else
			burst.Decal.Transparency = 1
			burst.Emitter.ParticleEmitter.Enabled = false
			if burst:FindFirstChild("Hitbox") then
				burst.Hitbox.DisableHitbox:Fire()
			end
			if burst:FindFirstChild("Sound") then
				burst.Sound:Stop()
			end
		end
	end
end

local screens = {
	shutScreen:WaitForChild("Display"):WaitForChild("Display"),
	shutDoor:WaitForChild("Door"):WaitForChild("Glass"):WaitForChild("SurfaceGui")
}
local cPanel = game.Workspace:WaitForChild("PrimaryInfoBoard")
local crScreens = {
	cPanel:WaitForChild("MainScreen"):WaitForChild("Display"),
	cPanel:WaitForChild("FuelScreen"):WaitForChild("Display"),
	cPanel:WaitForChild("PowerScreen"):WaitForChild("Display")
}
local failCaptions = {
	{Threshold = 100, Caption = "LIBERATE THE CORE!!!!!!!!"},
	{Threshold = 95, Caption = "Now's a good time for some DEMOCRACY!!!!!!!!!"},
	{Threshold = 75, Caption = "Democracy waits for no one - activate shutdown ASAP!"},
	{Threshold = 50, Caption = "If you wouldn't risk it on your trainee, DON'T RISK IT ON THE PBR! SHUT IT DOWN!"},
	{Threshold = 25, Caption = "For the love of Super Earth... WHAT DID YOU DO!??!??!????"},
	{Threshold = 0, Caption = "WE MAKING IT STRAIGHT TO THE BUNBUNMARU HEADLINES WITH THIS ONE 🔥🔥🔥🔥🔥🗣️🗣️🗣️🗣️🗣️🗣️📸🐦‍"},
}

-- Tweens
local dInfo = TweenInfo.new(7)
local dInfo2 = TweenInfo.new(3, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut)
local pInfo = TweenInfo.new(14, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut)

local openDoor = ts:Create(gunHolder:WaitForChild("Cover"), dInfo, {CFrame = targets:WaitForChild("CoverOpen").CFrame})
local closeDoor = ts:Create(gunHolder.Cover, dInfo, {CFrame = targets:WaitForChild("CoverClosed").CFrame})
local equip = ts:Create(piston, pInfo, {CFrame = targets:WaitForChild("PistonEquipped").CFrame})
local stow = ts:Create(piston, pInfo, {CFrame = targets:WaitForChild("PistonStowed").CFrame})
local fail = ts:Create(piston, TweenInfo.new(0.4, Enum.EasingStyle.Quad), {CFrame = targets:WaitForChild("PistonFailed").CFrame})

local openSDoor = ts:Create(shutDoor.Door.TPart, dInfo2, {CFrame = shutDoor.Targets.Open.CFrame})
local closeSDoor = ts:Create(shutDoor.Door.TPart, dInfo2, {CFrame = shutDoor.Targets.Origin.CFrame})
local openButton = ts:Create(shutPanel.ShutdownButton.Pivot, TweenInfo.new(0.3), {CFrame = shutPanel.ShutdownButton.Targets.Open.CFrame})
local closeButton = ts:Create(shutPanel.ShutdownButton.Pivot, TweenInfo.new(0.3), {CFrame = shutPanel.ShutdownButton.Targets.Closed.CFrame})

local sButtonPress = ts:Create(shutPanel.ShutdownButton.Button, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 0, true),
	{Position = shutPanel.ShutdownButton.Targets.ButtonOrigin.CFrame * Vector3.new(0, -0.05, 0)}
)

function convertToS(MS)
	local Seconds = (MS - MS%10)/10
	MS = MS - Seconds*10
	local Minutes = (Seconds - Seconds%60)/60
	Seconds = Seconds - Minutes*60
	Seconds = tostring(Seconds)
	if #Seconds==1 then
		Seconds = "0"..Seconds
	end
	return Seconds.."s"
end

--Returns time in Seconds.

local module = {}

-- Helper methods
local lightRoutine = nil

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

function alarmToggle(state)
	if state == true then
		lightRoutine = task.spawn(function()
			while true do
				for name, part in ipairs(gunHolder.Lights:GetChildren()) do
					if part.Name == "Light1" then
						part.Color = Color3.new(1, 0, 0)
					elseif part.Name == "Light2" then
						part.Color = Color3.new(1, 1, 1)
					else
						part.Color = Color3.new(0, 0, 1)
					end
				end
				task.wait(0.75)
				for name, part in ipairs(gunHolder.Lights:GetChildren()) do
					part.Color = Color3.new(0, 0, 0)
				end
				task.wait(0.75)
			end
		end)
		gunHolder.Speaker.Anthem:Play()
		gunHolder.Speaker.Alarm:Play()
		gunHolder.Speaker.Eagle:Play()
	else
		task.cancel(lightRoutine)
		for name, part in ipairs(gunHolder.Lights:GetChildren()) do
			part.Color = Color3.new(0, 0, 0)
		end
		gunHolder.Speaker.Anthem:Stop()
		gunHolder.Speaker.Alarm:Stop()
		gunHolder.Speaker.Eagle:Stop()
	end
end

function genBeam(startPoint, length, color)
	task.spawn(function()
		local beam = Instance.new("Part")
		beam.Shape = Enum.PartType.Cylinder
		beam.CFrame = CFrame.new(
			startPoint * Vector3.new(0, 0, length * -0.5),
			startPoint * Vector3.new(0, 0, length * -1)
		) * CFrame.Angles(0, math.rad(90), 0)
		beam.Size = Vector3.new(length, 1, 1)
		if typeof(color) == "Color3" then
			beam.Color = color
		else
			beam.Color = Color3.new(1, 1, 1)
		end
		beam.Material = Enum.Material.Neon
		beam.Anchored = true
		beam.CanTouch = false
		beam.CanCollide = false
		beam.CanQuery = false
		beam.Name = "Beam"
		beam.Parent = game.Workspace
		
		local shadow = beam:Clone()
		shadow.Name = "Shadow"
		shadow.Parent = game.Workspace
		local tween = ts:Create(shadow, TweenInfo.new(0.4, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
			{Size = Vector3.new(length, 4, 4), Transparency = 1}
		)
		local tween2 = ts:Create(beam, TweenInfo.new(0.6), {Transparency = 1})
		tween:Play()
		tween2:Play()
		tween2.Completed:Wait()
		
		beam:Destroy()
		shadow:Destroy()
		tween:Destroy()
		tween2:Destroy()
	end)
end

function hasProperty(part, prop)
	local success, err = pcall(function()
		return part[prop]
	end)
	return success
end

function toggleButton(name, state)
	if buttonsEnabled ~= true and state == true and name ~= nil then
		return nil
	end
	if buttonStatuses[name] == nil and name ~= nil then
		return nil
	end
	
	-- Enables or disables one of the buttons.
	-- If name ~= nil, toggles all buttons.
	local list = {}
	if name == nil then
		for name, value in pairs(buttonStatuses) do
			table.insert(list, name)
		end
	else
		list = {name}
	end
	
	-- Now loop through the list.
	for i, name in ipairs(list) do
		-- Check prerequisites first
		local flag = true
		if buttonStatuses[name]["Prerequisites"] then
			for i, v in ipairs(buttonStatuses[name]["Prerequisites"]) do
				if buttonStatuses[v] == nil or buttonStatuses[v]["Active"] ~= true then
					flag = false
				end
			end
		end
		if flag == false then -- Prereqs not met
			continue
		end
		
		buttonStatuses[name]["Active"] = state
		local obj = buttonStatuses[name]["Object"]
		-- Do the tweens
		if buttonStatuses[name]["Type"] == "Switch" then
			obj.Switch.Sound:Play()
			local targetCF = obj.Origin.CFrame
			if state == true then
				targetCF = CFrame.new(
					obj.Origin.CFrame * Vector3.new(0, -0.225, 0.225),
					obj.Origin.CFrame * Vector3.new(0, -0.45, 0.225)
				)
				obj.Light.Color = Color3.new(0.34902, 1, 0.34902)
			else
				obj.Light.Color = Color3.new(1, 0.34902, 0.34902)
			end
			local tween = ts:Create(obj.Switch,
				TweenInfo.new(0.2, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
				{CFrame = targetCF}
			)
			tween:Play()
			task.spawn(function()
				tween.Completed:Wait()
				tween:Destroy()
			end)
		elseif buttonStatuses[name]["Type"] == "Lever" then
			obj.LeverModel.Lever.Union.Sound:Play()
			local targetObj = obj.Targets.Active
			if state == false then
				targetObj = obj.Targets.Inactive
			end
			local tween = ts:Create(obj.LeverModel.Lever.Union,
				TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
				{CFrame = targetObj.CFrame}
			)
			tween:Play()
			task.spawn(function()
				tween.Completed:Wait()
				tween:Destroy()
			end)
		end
		
		-- Toggle statlight if that was the final
		if buttonStatuses[name]["Prerequisites"] then
			obj.Parent.StatLight.Color = Color3.new(0.313725, 1, 0.313725)
		end
		if name == "DisableBrake" then
			eBrakeTime = os.clock()
		end
	end
end

-- Initialize.
for name, value in pairs(buttonStatuses) do
	value["Object"]:WaitForChild("ClickPart"):WaitForChild("ClickDetector").MouseClick:Connect(function()
		toggleButton(name, true)
	end)
end

function updateBoardStat(name)
	local ch = shutBoard.Frame.Statuses:GetChildren()
	for i = 1, #ch do
		if ch[i].ClassName ~= "Frame" then continue end
		
		if ch[i].Name ~= name then
			ch[i].Symbol.BackgroundTransparency = 0.8
		else
			ch[i].Symbol.BackgroundTransparency = 0
		end
	end
end

function updateScreens(a)
	mode = a
	for i, display in ipairs(screens) do
		-- Show only the appropriate screen
		for q, v in ipairs(display:GetChildren()) do
			if v.ClassName == "Frame" then
				if mode == "Failed" then
					v.Visible = (mode == v.Name or mode == "Emergency") -- Shortcut
				end
				v.Visible = (mode == v.Name) -- Shortcut
			end
		end
	end
	
	-- Status
	if mode == "Normal" then
		updateBoardStat("Inactive")
	elseif mode == "Failed" then
		updateBoardStat("Failure")
	end
end

function timerUpdates()
	if cycling == false then
		return nil
	end
	
	-- Update fail chance and the shutdown screens
	if db == false then
		module.GetFailChance()
	end
	
	local display = nil
	for i, obj in ipairs(screens) do
		display = obj:FindFirstChild(mode)
		if display:FindFirstChild("InnerFrame") then
			display = display.InnerFrame -- Nested frame handling
		end
		
		if display:FindFirstChild("PanelStatuses") then
			-- Panel updates
			for name, value in ipairs(dValues.Panels:GetChildren()) do
				if value.Value >= dValues.ActivationThreshold.Value then -- Activated!
					display.PanelStatuses[value.Name].BackgroundColor3 = Color3.new(0, 1, 0)
					display.PanelStatuses[value.Name].Activations.Text = "✓"
				else
					display.PanelStatuses[value.Name].BackgroundColor3 = Color3.new(1, 1, 1)
					display.PanelStatuses[value.Name].Activations.Text = tostring(value.Value).."/"..tostring(dValues.ActivationThreshold.Value)
				end
			end
		end
		if display:FindFirstChild("Panels") then
			display.Panels.Text = tostring(dValues.PanelsActive.Value)
		end
		if display:FindFirstChild("TotalPanels") then
			display.TotalPanels.Text = "/"..tostring(dValues.ShutdownPanels.Value)
		end
		if display:FindFirstChild("ShutTimer") then
			display.ShutTimer.Text = formatTime(dValues.ShutdownWindow.Value)
		end
		if display:FindFirstChild("Timer") then
			display.Timer.Text = formatTime(dValues.Timer.Value)
		end
		if display:FindFirstChild("SuccessChance") then
			display.SuccessChance.Text = format_int(successChance, 2).."%"
		end
		if display:FindFirstChild("SuccessCaption") then
			for i = 1, #failCaptions do
				if successChance >= failCaptions[i]["Threshold"] then
					display.SuccessCaption.Text = failCaptions[i]["Caption"]
					break
				end
			end
		end
	end
	
	-- Laser/shield screen
	laserScreen.LiquidLevel.Bar.Size = UDim2.new(liquids.Shield.Remaining.Value/100, 0, 1, 0)
	if usedShield < 50 then
		laserScreen.LiquidLevel.Bar.BackgroundColor3 = Color3.new(0.356863, 0.47451, 0.588235)
		laserScreen.LiquidLevel.BackgroundColor3 = Color3.new(0.356863, 0.47451, 0.588235)
		laserScreen.Shield.TextColor3 = Color3.new(1, 0, 0)
		laserScreen.Effect.TextColor3 = Color3.new(1, 0, 0)
	else
		laserScreen.LiquidLevel.Bar.BackgroundColor3 = Color3.new(0.607843, 1, 1)
		laserScreen.LiquidLevel.BackgroundColor3 = Color3.new(0.607843, 1, 1)
		laserScreen.Shield.TextColor3 = Color3.new(0, 1, 0)
		laserScreen.Effect.TextColor3 = Color3.new(0, 1, 0)
	end
	if cStats.Temp.Value > 0 then -- Expiry at 6500 degrees
		laserScreen.Temp.Bar.Size = UDim2.new(
			(cStats.Temp.Value - 22)/6478, 0, 1, 0
		)
		laserScreen.Temp.Effect.Position = UDim2.new(laserScreen.Temp.Bar.Size.X.Scale, 0, 0, 0)
		laserScreen.Temp.Effect.Size = UDim2.new(
			500/6478, 0, 1, 0
		)
		laserScreen.MLEffect.Text = format_int(500 * -1).."°C"
	else -- Expiry at ???? degrees
		-- WIP
	end
	laserScreen.Shield.Text = format_int(liquids.Shield.Remaining.Value, 2).."%"
	laserScreen.Effect.Text = format_int(math.min(liquids.Shield.Remaining.Value, 50)/20, 1).." Farads"
	
	for i = 1, 2 do -- SL screens
		local folder = lasers:FindFirstChild("SL"..tostring(i))
		if folder == nil then
			continue
		end
		
		if folder.Integrity.Value == 100 then -- No issues
			laserScreen.SLStatus[folder.Name].Status.Text = "NO FAULTS"
			laserScreen.SLStatus[folder.Name].Status.TextColor3 = Color3.new(0, 1, 0)
			laserScreen.SLStatus[folder.Name].Laser.ImageColor3 = Color3.new(0, 1, 0)
		elseif folder.Integrity.Value > 30 then
			laserScreen.SLStatus[folder.Name].Status.Text = "DAMAGED ("..format_int(folder.Integrity.Value, 0).."%)"
			laserScreen.SLStatus[folder.Name].Status.TextColor3 = Color3.new(1, 1, 0)
			laserScreen.SLStatus[folder.Name].Laser.ImageColor3 = Color3.new(1, 1, 0)
		elseif folder.Integrity.Value > 0 then
			laserScreen.SLStatus[folder.Name].Status.Text = "SEVERE DMG ("..format_int(folder.Integrity.Value, 0).."%)"
			laserScreen.SLStatus[folder.Name].Status.TextColor3 = Color3.new(1, 0.5, 0)
			laserScreen.SLStatus[folder.Name].Laser.ImageColor3 = Color3.new(1, 0.5, 0)
		else
			laserScreen.SLStatus[folder.Name].Status.Text = "ded"
			laserScreen.SLStatus[folder.Name].Status.TextColor3 = Color3.new(1, 0, 0)
			laserScreen.SLStatus[folder.Name].Laser.ImageColor3 = Color3.new(1, 0, 0)
		end
	end
	
	-- Hydraulics/Liquid Screen
	hydraulicScreen.LiquidLevel.Bar.Size = UDim2.new(liquids[dValues.ShutdownLiquid.Value].Remaining.Value/100, 0, 1, 0)
	hydraulicScreen.Level.Text = format_int(liquids[dValues.ShutdownLiquid.Value].Remaining.Value, 2).."%"
	hydraulicScreen.Liquid.Text = dValues.ShutdownLiquid.Value
	if dValues.ShutdownLiquid.Value == "Coolant" then
		hydraulicScreen.LiquidLevel.BackgroundColor3 = Color3.new(0, 1, 1)
		hydraulicScreen.LiquidLevel.Bar.BackgroundColor3 = Color3.new(0, 1, 1)
	else
		hydraulicScreen.LiquidLevel.BackgroundColor3 = Color3.new(1, 0.5, 0)
		hydraulicScreen.LiquidLevel.Bar.BackgroundColor3 = Color3.new(1, 0.5, 0)
	end
	
	if usedLiquid < 50 then
		hydraulicScreen.Level.TextColor3 = Color3.new(1, 1, 0)
	end
	local faults = ""
	if liquids[dValues.ShutdownLiquid.Value].InDisabled.Value == true then
		faults += "Pump IN Disabled, "
	end
	if liquids[dValues.ShutdownLiquid.Value].OutDisabled.Value == true then
		faults += "Pump OUT Disabled, "
	end
	if faults == "" then
		faults = "None, "
	end
	faults = string.sub(faults, 1, -3)
	hydraulicScreen.Faults.Text = faults
	
	-- CR Screens
	if db == true then -- Shutdown in progress
		for i, obj in ipairs(crScreens) do
			if obj:FindFirstChild("ShutdownPrep") and obj.ShutdownPrep.Visible == true and obj.ShutdownPrep.Frame:FindFirstChild("InnerElements") then
				-- Update with correct info
				obj.ShutdownPrep.Frame.InnerElements.Task.Text = shutTask
				obj.ShutdownPrep.Frame.InnerElements.Temp.Text = format_int(cStats.Temp.Value, 0).."°C"
				obj.ShutdownPrep.Frame.InnerElements.Chance.Text = format_int(successChance, 2).."%"
				obj.ShutdownPrep.Frame.InnerElements.TempBar.Bar.Position = UDim2.new(
					(cStats.Temp.Value + 6500)/13000, 0, 0.5, 0
				)
			end
		end
	end
end

game:GetService("RunService").Heartbeat:Connect(timerUpdates)

module.Shutdown = function(overrideAll)
	local origin = os.clock()
	if overrideAll ~= true then
		if dValues.PanelsActive.Value < dValues.ShutdownPanels.Value then -- not enough panels
			return nil
		end
		if dValues.ShutdownWindow.Value <= 0 then -- already expired lol
			return nil
		end
	end
	if db == true then -- Already doing somtehing
		return nil
	end
	local success = nil
	
	db = true
	buttonsEnabled = false
	sScriptService.Timer.Enabled = false
	dTracker:Pause(nil) -- So you don't accidentally whoopsie lol
	rStorage.CutsceneManagement.StartCutscene:FireAllClients("Shutdown")
	
	local originMusic = rStorage.ServerMusic.Music.SoundId
	local originPos = rStorage.ServerMusic.Music.TimePosition
	local originAuth = rStorage.ServerMusic.Author.Value
	local originOrigins = rStorage.ServerMusic.Originals.Value
	local originVol = rStorage.ServerMusic.Volume.Value
	local originTemp = cStats.Temp.Value
	Music.PlaySong(Audio.Music.Events["Like And Subscribe ~ Termination"].SoundId,
		1.5, nil, "Xenogenesis, Pure Furies")
	annunciators.ToggleAnnunciator:Fire("PrayToRNGesus", true)
	screenModule.ToggleOverlay("ShutdownPrep", true)
	
	local beatlength = 60/145
	local target = os.clock()
	local function syncWait(duration)
		target += duration
		repeat
			task.wait()
		until os.clock() >= target
	end
	
	alarmToggle(true)
	closeButton:Play()
	sButtonPress:Play()
	shutPanel.ShutdownButton.Button.Press:Play()
	shutPanel.ShutdownButton.Button.Loop:Stop()
	
	-- Stop any shield drain
	thermals.ChangeThermal("Shield", 0)
	thermals.ChangeThermal("Coolant", 0)
	thermals.ChangeThermal("Heatant", 0)
	thermals.ChangePump("Shield", 0)
	thermals.ChangePump("Coolant", 0)
	thermals.ChangePump("Heatant", 0)
	shutTask = "Force disabling thermal systems"
	-- Replace with manual shield drain
	module.GetFailChance()
	shutTime = os.clock()
	
	local lTween = ts:Create(liquids.Shield.Remaining,
		TweenInfo.new(beatlength * 64 * usedShield/50, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
		{Value = liquids.Shield.Remaining.Value - usedShield}
	)
	local tempTween = ts:Create(cStats.Temp, TweenInfo.new(beatlength * 136),
		{Value = originTemp - (500 + (10 * (lasers.SL1.Integrity.Value + lasers.SL2.Integrity.Value)/2 * 
			(usedShield/50)))}
	)
	lTween:Play()
	tempTween:Play()
	-- Activate SLs
	lasers.SL1.Power.Value = lasers.SL1.Integrity.Value/2
	lasers.SL2.Power.Value = lasers.SL2.Integrity.Value/2
	for i = 1, 8 do
		lasers["PL"..tostring(i)].Power.Value = 0
	end
	cStats.RateChangers.Power.Value = 5
	syncWait(beatlength * 1)
	shutTask = "Reforming shield"
	syncWait(beatlength * 1)
	shutTask = "Overloading MLs"
	syncWait(beatlength * 6)
	
	-- Shutdown initial activation
	openDoor:Play()
	shutTask = "Opening THE BIG ONE's door"
	task.wait(2)
	equip:Play()
	shutTask = "Extending THE BIG ONE"
	task.wait(3)
	local rand = Random.new()
	local rng = rand:NextNumber()
	if rng <= math.clamp((shutTime - eBrakeTime - 15)/30, 0, 1) then
		-- Hydraulic failure!
		success = "Miss"
		equip:Pause()
		piston.Parent.PistonHolder.PistonFail:Play()
		fail:Play()
		shutTask = "OH #### WE'RE DEAD"
	end
	task.wait(3)
	syncWait(beatlength * 32)
	
	-- Chip hat kicks in, start pumping stuff
	if success == "Miss" then
		shutTask = "Refilling THE BIG ONE, AS IF THAT MATTERS BECAUSE IT'S GONNA MISS ANYWAY"
	else
		shutTask = "Refilling THE BIG ONE"
	end
	if liquids:FindFirstChild(dValues.ShutdownLiquid.Value) then
		-- Up to 50% of the target liquid will be used (impacts failchance)
		usedLiquid = math.min(50, liquids[dValues.ShutdownLiquid.Value].Remaining.Value)
		local lTween = ts:Create(liquids[dValues.ShutdownLiquid.Value].Remaining,
			TweenInfo.new(beatlength * 64, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
			{Value = liquids[dValues.ShutdownLiquid.Value].Remaining.Value - usedLiquid}
		)
		lTween:Play()
	else
		warn("okay buddy "..dValues.ShutdownLiquid.Value.." isn't a reactor liquid, try again")
	end
	gunHolder.PipingPart.Transfer:Play()
	syncWait(beatlength * 32)
	
	-- The next instrument kicks in
	syncWait(beatlength * 32)
	
	-- Final charging! Liquid all pumped!
	if success == "Miss" then
		shutTask = "Charging THE BIG ONE so it can MISS EITHER WAY"
	else
		shutTask = "Charging THE BIG ONE"
	end
	alarmToggle(false)
	gunHolder.PipingPart.Transfer:Stop()
	gun.ParticlePart.Center.Charge.Enabled = true
	gun.ParticlePart.Center.ChargeInner.Enabled = true
	gun.Muzzle.Windup:Play()
	syncWait(beatlength * 30)
	gun.ParticlePart.Center.Charge.Enabled = false
	gun.ParticlePart.Center.ChargeInner.Enabled = false
	if success == "Miss" then
		shutTask = "AMERICA!!!!!!!!!!!!!!"
	else
		shutTask = "AMERICA!!!!!!!!!!!!!!"
	end
	syncWait(beatlength * 2)
	
	-- BOOOOOOOOOMMMMM
	shutTask = "BOOOOOOOOOMMMMM"
	gun.ParticlePart.Shockwave:Emit(1)
	local bColor = Color3.new(0, 1, 1)
	if dValues.ShutdownLiquid.Value == "Coolant" then
		bColor = Color3.new(0, 1, 1)
		core.CenterParticles.BigOne_Coolspray.Enabled = true
	else
		bColor = Color3.new(1, 0.333333, 0)
		core.CenterParticles.BigOne_Hotspray.Enabled = true
	end
	genBeam(
		CFrame.new(
			gun.Muzzle.CFrame * Vector3.new(gun.Muzzle.Size.X / 2, 0, 0),
			gun.Muzzle.Position
		),
		138, bColor
	)
	gun.Muzzle.Shot:Play()
	gun.Muzzle.Eagle:Play()

	-- Check if miss
	if success == "Miss" then
		local superTween = ts:Create(cStats.Temp, TweenInfo.new(beatlength * 16, Enum.EasingStyle.Quad),
			{Value = originTemp}
		)
		lasers.SL1.Power.Value = 0
		lasers.SL2.Power.Value = 0
		cStats.RateChangers.Power.Value = 0
		superTween:Play()
		syncWait(beatlength * 16)
		superTween:Destroy()
		cStats.Temp.Value = originTemp
	else -- Attempt to restabilize. Rapidly tween the temperature...
		local superTween = ts:Create(cStats.Temp, TweenInfo.new(2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
			{Value = targetTemp}
		)
		local coreTween = ts:Create(core.Inner, TweenInfo.new(2), {Transparency = 0.5})
		core.Inner.PointLight.Enabled = false
		superTween:Play()
		coreTween:Play()
		rng = rand:NextNumber()
		if rng > stabChance/100 then
			success = false -- Stabilization not worked
			task.wait(2)
			shutTask = "wait"
			superTween:Destroy()
			coreTween:Destroy()
			superTween = ts:Create(cStats.Temp, TweenInfo.new(beatlength * 16 - 2),
				{Value = originTemp}
			)
			core.Inner.PointLight.Enabled = true
			coreTween = ts:Create(core.Inner, TweenInfo.new(2), {Transparency = 0})
			superTween:Play()
			coreTween:Play()
			task.wait(0.8)
			shutTask = "uh oh"
			task.wait(0.6)
			shutTask = "WHY ISN'T IT DISSIPATING?"
			task.wait(0.6)
			shutTask = "GET OUTTA HERE!!!!!!!!!"
			syncWait(beatlength * 16)
			lasers.SL1.Power.Value = 0
			lasers.SL2.Power.Value = 0
			cStats.RateChangers.Power.Value = 0
			
			core.CenterParticles.BigOne_Coolspray.Enabled = false
			core.CenterParticles.BigOne_Hotspray.Enabled = false
		else -- SUCCESS! *ayden noises*
			success = true
			dTracker:End(nil, {Advance = true, Shutdown = true})
			task.wait(2)
			shutTask = "Dissipating core"
			panels:Deactivate()
			hazards:ToggleGroup("", false)
			dValues.PhaseName.Value = "Shutdown Success"
			cStats.CoreOnline.Value = false
			dValues.FreeRewinds.Value = true
			alarms.StopAlarms()
			lights.RestoreLights(Color3.new(1, 1, 1))
			lasers.SL1.Power.Value = 0
			lasers.SL2.Power.Value = 0
			cStats.RateChangers.Power.Value = 0
			lights.MainLaserMode(Color3.new(0, 0, 0))
			
			superTween:Destroy()
			coreTween:Destroy()
			superTween = ts:Create(cStats.Temp, TweenInfo.new(2),
				{Value = 22}
			)
			superTween:Play()
			-- Disable all particles
			local parts = core:GetDescendants()
			local trwens = {}
			for i = 1, #parts do
				if parts[i].ClassName == "ParticleEmitter" then
					parts[i].Enabled = false
				elseif parts[i].ClassName == "MeshPart" then
					local tweensss = ts:Create(parts[i], TweenInfo.new(2), {Transparency = 1})
					tweensss:Play()
					table.insert(trwens, tweensss)
				end
			end
			local sTween = ts:Create(core.Inner.CoreHum, TweenInfo.new(2), {PlaybackSpeed = 0})
			sTween:Play()
			table.insert(trwens, sTween)
			task.wait(2)
			screenModule.ToggleOverlay("ShutdownPrep", false)
			screenModule.ToggleOverlay("Saved", true)
			syncWait(beatlength * 64)
			for i = 1, #trwens do
				trwens[i]:Destroy()
			end
			syncWait(beatlength * 36)
			dValues.InEvent.Value = false -- Triggers end of disaster

			core.CenterParticles.BigOne_Coolspray.Enabled = false
			core.CenterParticles.BigOne_Hotspray.Enabled = false
		end
	end
	
	-- End of shutdown
	annunciators.ToggleAnnunciator:Fire("PrayToRNGesus", false)
	screenModule.ToggleOverlay("ShutdownPrep", false)
	if success ~= true then
		Music.PlaySong(originMusic, originVol, originAuth, originOrigins, originPos)
		sScriptService.Timer.Enabled = true
		dTracker:Resume()
		updateScreens("Failed")
		if success == "Miss" then
			shutScreen.Display.Display.Failed.InnerFrame.Subheading.Text = "CONDITION 2: YOU MISSED!??????????"
		elseif (cStats.Temp.Value >= 0 and dValues.ShutdownLiquid.Value == "Heatant") or
			(cStats.Temp.Value < 0 and dValues.ShutdownLiquid.Value == "Coolant") then
			shutScreen.Display.Display.Failed.InnerFrame.Subheading.Text = "CONDITION 3: WHY??????????????????"
		else
			shutScreen.Display.Display.Failed.InnerFrame.Subheading.Text = "CONDITION 4: DISSIPATION FAILED"
		end
	end
	db = false
end

module.GetFailChance = function()
	if cycling ~= true then
		return 0
	end
	
	-- On a scale of 0-100.
	local temp = 0
	
	-- HYDRAULICS: The entire structure weighs 56043.36916651577.
	-- If 1 RMU = 10kg, this is 560,433.36916651577 kg.
	-- Assume g = 9.81. Ramp is at a 22.5 deg angle.
	-- Fg = mg = 9.81(560433...) = 5,492,250.18 N
	-- Actual force for la ramp = Fg sin(22.5 deg)
	-- which = 2,101,793.15 N of force!
	-- The piston itself is 2.5s * 2.5s = 0.84m * 0.84m = 0.7056m^2
	-- but since we have better ideas, the inside one is 9x9 (2.52m * 2.52m)
		-- = 6.3504m^2
	-- Pressure = N/m^2 = 330,970Pa = 0.33MPa MINIMUM
	-- With coeff. of friction & acceleration in mind, 0.5MPa is okay
	-- Let's assume an input area of 0.01m^2, force is still 5,000N (A LOT)
	-- just say we custom made the pump bc this is a lot of force
	
	-- LIQUID: Applies a counter effect, depending on stuff ig
	-- Coolant applies 60 degrees cooling per % of liquid. (3,000 max)
	-- Heatant applies 40 degrees heating per % of liquid. (2,000 max)
	usedLiquid = math.min(50, liquids[dValues.ShutdownLiquid.Value].Remaining.Value)
	-- At maximum shutdown limit (6,500 degrees), a FULL 50% charge
	-- AND a FULL 50% charge of SL shield
	-- AND both MLs, both SLs working 100%
	-- will result in a 100% chance of success.
	usedShield = math.min(50, liquids.Shield.Remaining.Value)
	
	-- MLs will siphon out additional energy, stabilizing the reactor.
	-- This stabilizes 5 degrees per % of integrity. (1,000 max)
	mlEffect = 500 -- (wip)
	
	-- SLs will reinforce the shield, stabilizing the reactor.
	-- This stabilizes 10 degrees per % of integrity. (1,500 max)
	-- HOWEVER, this effect will be cut short with <50% of Shield.
	-- With 40% Shield fluid, the effect is 80% of normal, etc.
	slEffect = 10 * (lasers.SL1.Integrity.Value + lasers.SL2.Integrity.Value)/2 * 
		(usedShield/50)
	
	-- The probability of success depends on the temperature after
	-- firing the shutdown gun.
	-- At ±250 degrees, the chance is 100%. At ±2,000 degrees, the
	-- chance is 0%.
	-- It's impossible to OVERstabilize the core in most cases; in a
	-- meltdown, the core won't go below 22 degrees, and same for a
	-- freezedown and not going ABOVE 22 degrees.
	local adjustTotal = slEffect + mlEffect
	
	if cStats.Temp.Value >= 0 then -- Meltdown!
		adjustTotal *= -1
	end
	if dValues.ShutdownLiquid.Value == "Coolant" then
		adjustTotal -= (60 * usedLiquid)
	else
		adjustTotal += (40 * usedLiquid)
	end
	if cStats.Temp.Value < 0 then -- Freezedown!
		targetTemp = math.min(22, cStats.Temp.Value + adjustTotal)
	else
		targetTemp = math.max(22, cStats.Temp.Value + adjustTotal)
	end
	
	temp = math.clamp(
		((1 - (math.abs(targetTemp - 22) - 250)/1750)) * 100,
		0, 100)
	stabChance = temp
	-- The E-Brake keeps the hydraulic system from imploding on itself.
	-- 15 seconds after releasing it, the chance of a hydraulic failure
	-- starts increasing, to 100% at 75 seconds after releasing it.
	-- A hydraulic failure will always misalign the gun, and the shot will miss.
	if sScriptService.Timer.Enabled == true then
		shutTime = os.clock()
	end
	temp *= math.clamp(1 - (shutTime - eBrakeTime - 15)/30, 0, 1)
	successChance = temp
	
	-- Unless you manage to overshoot to at least 2,000 degrees,
	-- during a normal freezedown, while also having (???)...
	-- ...in which case something evil will happen.
end

module.StartTrackingCycle = function()
	-- Enable this at the start of every disaster. This is the main logic loop
	if cycling == true then
		return nil
	end

	task.spawn(function()
		cycling = true
		screenModule.ToggleOverlay("Saved", false)
		screenModule.ToggleOverlay("ShutdownPrep", false)
		shutTask = ""
		repeat
			task.wait()
		until dValues.ShutdownWindow.Value > 0
		-- Shutdown enabled
		eBrakeTime = math.huge
		print("Shutdown window is active!")
		annunciators.ToggleAnnunciator:Fire("ShutdownAvailable", true)
		updateScreens("Emergency")

		local connections = {

		}
		local shutLogic = task.spawn(function()
			-- First, update for panels
			updateBoardStat("Pending")
			local function onPanels()
				shutScreen.Display.Display.Emergency.NextStep.Text = 
					"Activate "..tostring(math.max(dValues.ShutdownPanels.Value - dValues.PanelsActive.Value, 0))..
					" more E-Panels"
			end
			local connect = dValues.PanelsActive.Changed:Connect(onPanels)
			table.insert(connections, connect)
			onPanels()

			repeat
				task.wait()
			until dValues.PanelsActive.Value >= dValues.ShutdownPanels.Value
			connect:Disconnect()
			logs.MakeEntry("SHUTDOWN ROOM OPENED!", Color3.new(0, 1, 0), {TextBoth = true, TimeBoth = true})
			game.Workspace.TaskBillboards.Shutdown.BillboardGui.Enabled = true
			
			-- Put up the obstacles and stuff here.
			obbyTweens.Off:Pause()
			obbyTweens.On:Play()
			for i, v in ipairs(shutPipes:GetChildren()) do
				togglePipe(v, true)
			end
			
			for i, v in ipairs(shutObby:GetChildren()) do
				if v.Name == "Spinny" then 
					v:FindFirstChild("SpinnyRing"):FindFirstChild("HingeConstraint").AngularVelocity = math.random(1, 2)
					if math.random(1, 2) == 2 then
						v:FindFirstChild("SpinnyRing"):FindFirstChild("HingeConstraint").AngularVelocity = -math.random(1, 2)
					end
				end
			end
			-- Now, BUTTON TIME
			updateBoardStat("Priming")
			buttonsEnabled = true
			openSDoor:Play() -- open shutdown room door
			game.Workspace.ObstacleCourseExitDoors.SkipObbyDoors.Openable.Value = true -- also unlock skip obby doors
			shutScreen.Display.Display.Emergency.NextStep.Text = "just press every button in here lol"

			while true do
				-- Wait until all the buttons in buttonStatuses are active
				local success = true
				for i, v in pairs(buttonStatuses) do
					if v["Active"] ~= true then
						success = false
						break
					end
				end
				if success then
					break
				end
				task.wait()
			end

			-- And finally... THE BIG ONE!
			updateBoardStat("Activated")
			shutScreen.Display.Display.Emergency.NextStep.Text = "LIBERATE THE CORE!!!!!!!!!"
			openButton:Play()
			shutPanel.ShutdownButton.Button.ClickDetector.MaxActivationDistance = 32
			shutPanel.ShutdownButton.Button.Loop:Play()

			local final = shutPanel.ShutdownButton.Button.ClickDetector.MouseClick:Connect(function(plr)
				if plr.Character:FindFirstChild("Humanoid") == nil then
					return nil
				end
				if plr.Character.Humanoid.Health <= 0 then
					return nil
				end
				if buttonsEnabled == false then
					return nil
				end

				module.Shutdown()
			end)
			table.insert(connections, final)

			repeat
				task.wait()
			until buttonsEnabled == false or db == true
			shutPanel.ShutdownButton.Button.ClickDetector.MaxActivationDistance = 0
			final:Disconnect()
		end)

		repeat
			task.wait()
		until dValues.ShutdownWindow.Value <= 0
		-- Shutdown expired
		annunciators.ToggleAnnunciator:Fire("ShutdownAvailable", false)
		shutPanel.ShutdownButton.Button.ClickDetector.MaxActivationDistance = 0
		if shutScreen.Display.Display.Failed.InnerFrame.Subheading.Text == "" then
			shutScreen.Display.Display.Failed.InnerFrame.Subheading.Text = "CONDITION 1: SHUTDOWN EXPIRED"
			annunciators.ToggleAnnunciator:Fire("ShutdownExpired", true)
		end
		game.Workspace.TaskBillboards.Shutdown.BillboardGui.Enabled = false
		buttonsEnabled = false
		closeButton:Play()
		for i = 1, #connections do -- Wrap up loose ends
			if connections[i] then
				connections[i]:Disconnect()
			end
		end
		task.cancel(shutLogic)
		updateScreens("Failed")

		repeat
			task.wait()
		until dValues.TotalTime.Value <= 0
		-- boom
		updateScreens("Normal")

		toggleButton(nil, false)
		shutPanel.Lasers.StatLight.Color = Color3.new(1, 0.313725, 0.313725)
		shutPanel.Hydraulics.StatLight.Color = Color3.new(1, 0.313725, 0.313725)
		closeSDoor:Play()
		closeDoor:Play()
		closeButton:Play()
		stow:Play()
		shutScreen.Display.Display.Failed.InnerFrame.Subheading.Text = ""
		annunciators.ToggleAnnunciator:Fire("ShutdownAvailable", false)
		annunciators.ToggleAnnunciator:Fire("ShutdownExpired", false)
		annunciators.ToggleAnnunciator:Fire("ShutdownMissed", false)
		annunciators.ToggleAnnunciator:Fire("ShutdownFailed", false)
		obbyTweens.On:Pause()
		obbyTweens.Off:Play()
		for i, v in ipairs(shutPipes:GetChildren()) do
			togglePipe(v, false)
		end
		cycling = false
	end)
end

module.GetMass = function() -- For the entire gun structure
	local calcMass = 0
	for name, part in ipairs(gunHolder.Cart:GetDescendants()) do
		if hasProperty(part, "Mass") then
			calcMass += part.Mass
		end
	end
	for name, part in ipairs(gun:GetDescendants()) do
		if hasProperty(part, "Mass") then
			calcMass += part.Mass
		end
	end
	return calcMass
end

return module